import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;

import '../economy/cosmetic_image_engine.dart';
import '../economy/cosmetic_image_encoding_stub.dart'
    if (dart.library.js_interop) '../economy/cosmetic_image_encoding_web.dart';
import 'waste_illustration.dart';

/// Prepares one recognizable specimen for the game's square artwork slot.
Future<Uint8List> prepareWasteSprite(
  Uint8List source, {
  List<ui.Offset> outline = const [],
  double padding = 20,
  bool stylized = false,
}) async {
  final info = inspectCosmeticSource(source);
  const workingSize = 512;
  final ratio = workingSize / math.max(info.size.width, info.size.height);
  final scale = math.min(1.0, ratio);
  final ui.Codec codec;
  try {
    codec = await ui.instantiateImageCodec(
      source,
      targetWidth: math.max(1, (info.size.width * scale).round()),
      targetHeight: math.max(1, (info.size.height * scale).round()),
    );
  } on Exception {
    throw const FormatException('This image could not be decoded.');
  }
  try {
    if (codec.frameCount != 1) {
      throw const FormatException('Choose a still photo or transparent image.');
    }
    final decoded = (await codec.getNextFrame()).image;
    ui.Image image = decoded;
    try {
      if (outline.isNotEmpty) image = await _clipOutline(decoded, outline);
      final pixels = (await image.toByteData(
        format: kIsWeb
            ? ui.ImageByteFormat.rawStraightRgba
            : ui.ImageByteFormat.rawRgba,
      ))!.buffer.asUint8List();
      final bounds = _isolateSpecimen(
        pixels,
        image.width,
        image.height,
        removeBackground: outline.isEmpty,
      );
      if (stylized) {
        illustrateWaste(
          pixels,
          image.width,
          image.height,
          straightAlpha: kIsWeb,
        );
      } else if (outline.isNotEmpty) {
        return await _encodeSprite(image, bounds, padding);
      }
      final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
      final descriptor = ui.ImageDescriptor.raw(
        buffer,
        width: image.width,
        height: image.height,
        pixelFormat: ui.PixelFormat.rgba8888,
      );
      try {
        final cutout = await descriptor.instantiateCodec();
        try {
          final frame = (await cutout.getNextFrame()).image;
          try {
            return await _encodeSprite(frame, bounds, padding);
          } finally {
            frame.dispose();
          }
        } finally {
          cutout.dispose();
        }
      } finally {
        descriptor.dispose();
        buffer.dispose();
      }
    } finally {
      if (!identical(image, decoded)) image.dispose();
      decoded.dispose();
    }
  } finally {
    codec.dispose();
  }
}

Future<Uint8List> wasteSpriteThumbnail(Uint8List sprite) async {
  final codec = await ui.instantiateImageCodec(sprite, targetWidth: 96);
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

const _plainBackground = FormatException(
  'Use a photo of one item with a plain, contrasting background and space '
  'around the object, or upload a transparent cutout.',
);

ui.Rect _isolateSpecimen(
  Uint8List rgba,
  int width,
  int height, {
  required bool removeBackground,
}) {
  final count = width * height;
  final edge = <int>[
    for (var x = 0; x < width; x++) ...[x, (height - 1) * width + x],
    for (var y = 1; y < height - 1; y++) ...[y * width, y * width + width - 1],
  ];
  if (removeBackground &&
      edge.where((i) => rgba[4 * i + 3] < 16).length < edge.length ~/ 2) {
    _removePlainBackground(rgba, width, height, edge);
  }
  var left = width, right = -1, top = height, bottom = -1, visible = 0;
  for (var i = 0; i < count; i++) {
    if (rgba[4 * i + 3] < 16) continue;
    final x = i % width;
    final y = i ~/ width;
    left = math.min(left, x);
    right = math.max(right, x);
    top = math.min(top, y);
    bottom = math.max(bottom, y);
    visible++;
  }
  if (right - left < 11 || bottom - top < 11 || visible < count * .006) {
    throw const FormatException(
      'The item is too small or blends into the background. Use a closer photo with stronger contrast.',
    );
  }
  return ui.Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    (right + 1).toDouble(),
    (bottom + 1).toDouble(),
  );
}

void _removePlainBackground(
  Uint8List rgba,
  int width,
  int height,
  List<int> edge,
) {
  final count = width * height;
  const tolerance = 36;
  final reference = List.generate(3, (channel) {
    final colors = edge.map((i) => rgba[i * 4 + channel]).toList()..sort();
    return colors[colors.length ~/ 2];
  });
  bool resemblesBackground(int i) {
    final offset = i * 4;
    return (rgba[offset] - reference[0]).abs() <= tolerance &&
        (rgba[offset + 1] - reference[1]).abs() <= tolerance &&
        (rgba[offset + 2] - reference[2]).abs() <= tolerance;
  }

  if (edge.where(resemblesBackground).length < edge.length * .90) {
    throw _plainBackground;
  }
  final queue = Int32List(count);
  var tail = 0;
  void visit(int i) {
    final offset = i * 4;
    if (rgba[offset + 3] == 0 || !resemblesBackground(i)) return;
    // Premultiplied RGBA requires all channels to be zero for a clear pixel.
    rgba.fillRange(offset, offset + 4, 0);
    queue[tail++] = i;
  }

  for (final i in edge) {
    visit(i);
  }
  for (var head = 0; head < tail; head++) {
    final i = queue[head];
    final x = i % width;
    if (x > 0) visit(i - 1);
    if (x < width - 1) visit(i + 1);
    if (i >= width) visit(i - width);
    if (i < count - width) visit(i + width);
  }
  if (tail < count * .16) throw _plainBackground;
}

Future<ui.Image> _clipOutline(ui.Image image, List<ui.Offset> outline) async {
  if (outline.length < 3 || outline.length > 2048) {
    throw const FormatException('Draw a closed outline around one object.');
  }
  final path = ui.Path()
    ..addPolygon([
      for (final point in outline)
        ui.Offset(point.dx * image.width, point.dy * image.height),
    ], true);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..clipPath(path)
    ..drawImage(image, ui.Offset.zero, ui.Paint());
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(image.width, image.height);
  } finally {
    picture.dispose();
  }
}

Future<Uint8List> _encodeSprite(
  ui.Image image,
  ui.Rect bounds,
  double padding,
) async {
  const canvasSize = 384;
  final contentSize = canvasSize - 2 * padding.clamp(8, 56);
  final scale = contentSize / bounds.longestSide;
  final destination = ui.Rect.fromCenter(
    center: const ui.Offset(canvasSize / 2, canvasSize / 2),
    width: bounds.width * scale,
    height: bounds.height * scale,
  );
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    bounds,
    destination,
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  try {
    final sprite = await picture.toImage(canvasSize, canvasSize);
    try {
      final png = (await sprite.toByteData(format: ui.ImageByteFormat.png))!;
      final webp = await encodeCosmeticWebp(sprite);
      return webp != null && webp.length < png.lengthInBytes
          ? webp
          : png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      sprite.dispose();
    }
  } finally {
    picture.dispose();
  }
}

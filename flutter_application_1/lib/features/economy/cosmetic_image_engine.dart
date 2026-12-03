import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';

import 'catcher_bin_processing.dart';
import 'cosmetic_image_encoding_stub.dart'
    if (dart.library.js_interop) 'cosmetic_image_encoding_web.dart';
import 'shop_artwork_rules.dart';

const cosmeticSourceLimit = 8 * 1024 * 1024;
const cosmeticDraftInputLimit = 16 * 1024 * 1024;
const cosmeticOutputLimit = 3 * 1024 * 1024;
const cosmeticPixelLimit = 8 * 1024 * 1024;

class CosmeticSourceInfo {
  const CosmeticSourceInfo(this.size, this.mimeType, this.byteSize);

  final CosmeticDimensions size;
  final String mimeType;
  final int byteSize;
}

class ProcessedCosmeticImage {
  ProcessedCosmeticImage(
    this.bytes,
    this.size,
    this.mimeType,
    this.transparency,
    this.source, {
    this.visibleBounds,
    this.placementBounds,
    this.scenery,
  }) : hash = sha256.convert(bytes).toString();

  final Uint8List bytes;
  final CosmeticDimensions size;
  final String mimeType;
  final bool transparency;
  final CosmeticSourceInfo source;
  final ui.Rect? visibleBounds;
  final ui.Rect? placementBounds;
  final ({String accent, bool busy})? scenery;
  final String hash;
  String get extension => mimeType == 'image/webp' ? 'webp' : 'png';

  CosmeticAssetReference reference(String path) => CosmeticAssetReference(
    path,
    source: source.size,
    processed: size,
    mimeType: mimeType,
    byteSize: bytes.length,
    sha256: hash,
  );
}

/// Read dimensions before decoder allocation. The decoder still has to
/// successfully decode exactly one frame and fit the same resource limits.
CosmeticSourceInfo inspectCosmeticSource(Uint8List bytes) {
  if (bytes.length > cosmeticSourceLimit) {
    throw const FormatException('Choose a source image up to 8 MiB.');
  }
  if (bytes.length < 16) {
    throw const FormatException('The file is too short to be an image.');
  }
  final data = ByteData.sublistView(bytes);
  String tag(int offset, int length) =>
      String.fromCharCodes(bytes.sublist(offset, offset + length));
  CosmeticSourceInfo checked(int width, int height, String mime) {
    _checkSourceSize(width, height);
    return CosmeticSourceInfo(
      CosmeticDimensions(width, height),
      mime,
      bytes.length,
    );
  }

  if (data.getUint32(0) == 0x89504e47 &&
      data.getUint32(4) == 0x0d0a1a0a &&
      bytes.length >= 24 &&
      tag(12, 4) == 'IHDR') {
    return checked(data.getUint32(16), data.getUint32(20), 'image/png');
  }
  if (data.getUint16(0) == 0xffd8) {
    var offset = 2;
    while (offset + 4 <= bytes.length && bytes[offset++] == 0xff) {
      while (offset < bytes.length && bytes[offset] == 0xff) {
        offset++;
      }
      if (offset + 3 > bytes.length) break;
      final marker = bytes[offset++];
      final length = data.getUint16(offset);
      if (length < 2 || offset + length > bytes.length || marker == 0xda) break;
      if (marker >= 0xc0 &&
          marker <= 0xcf &&
          !const {0xc4, 0xc8, 0xcc}.contains(marker) &&
          length >= 7) {
        return checked(
          data.getUint16(offset + 5),
          data.getUint16(offset + 3),
          'image/jpeg',
        );
      }
      offset += length;
    }
    throw const FormatException('The JPEG header is damaged.');
  }
  if (tag(0, 4) == 'RIFF' && tag(8, 4) == 'WEBP') {
    int little24(int offset) =>
        bytes[offset] | bytes[offset + 1] << 8 | bytes[offset + 2] << 16;
    for (var offset = 12; offset + 8 <= bytes.length;) {
      final type = tag(offset, 4);
      final length = data.getUint32(offset + 4, Endian.little);
      final start = offset + 8;
      if (start + length > bytes.length) break;
      if (type == 'VP8X' && length >= 10) {
        if ((bytes[start] & 2) != 0) {
          throw const FormatException('Choose a still WebP image.');
        }
        return checked(
          little24(start + 4) + 1,
          little24(start + 7) + 1,
          'image/webp',
        );
      }
      if (type == 'VP8L' && length >= 5 && bytes[start] == 0x2f) {
        final bits = data.getUint32(start + 1, Endian.little);
        return checked(
          (bits & 0x3fff) + 1,
          ((bits >> 14) & 0x3fff) + 1,
          'image/webp',
        );
      }
      if (type == 'VP8 ' && length >= 10 && little24(start + 3) == 0x2a019d) {
        return checked(
          data.getUint16(start + 6, Endian.little) & 0x3fff,
          data.getUint16(start + 8, Endian.little) & 0x3fff,
          'image/webp',
        );
      }
      offset = start + length + (length & 1);
    }
    throw const FormatException('The WebP header is damaged.');
  }
  throw const FormatException('Choose a PNG, JPEG or WebP image.');
}

void _checkSourceSize(int width, int height) {
  if (width < 1 ||
      height < 1 ||
      width > 4096 ||
      height > 4096 ||
      width * height > cosmeticPixelLimit) {
    throw const FormatException(
      'Images must fit 4096 pixels per side and 8 megapixels.',
    );
  }
}

String _assetCategory(CosmeticMode mode) => mode.category.name;

/// Normalized point in the decoded, orientation-correct image. Crop happens
/// only for avatars or when the caller explicitly enables the scenery crop.
ui.Rect cosmeticCrop(int width, int height, double ratio, ui.Offset focus) {
  final cropWidth = math.min(width.toDouble(), height * ratio);
  final cropHeight = math.min(height.toDouble(), width / ratio);
  return ui.Rect.fromLTWH(
    (focus.dx * width - cropWidth / 2).clamp(0.0, width - cropWidth),
    (focus.dy * height - cropHeight / 2).clamp(0.0, height - cropHeight),
    cropWidth,
    cropHeight,
  );
}

Future<ProcessedCosmeticImage> processCosmeticImage(
  Uint8List bytes,
  CosmeticMode mode, {
  bool thumbnail = false,
  bool trustedPng = false,
  double? cropRatio,
  double zoom = 1,
  bool educationalScene = false,
  ui.Offset focus = const ui.Offset(.5, .5),
  CatcherBinAdjustment binAdjustment = const CatcherBinAdjustment(),
}) async {
  final header = inspectCosmeticSource(bytes);
  await Future<void>.delayed(Duration.zero);
  final ui.Codec codec;
  try {
    codec = await ui.instantiateImageCodec(bytes);
  } on Object {
    throw const FormatException(
      'This image could not be decoded. Try exporting it again.',
    );
  }
  try {
    if (codec.frameCount != 1) {
      throw const FormatException('Use a still image with one frame.');
    }
    final decoded = (await codec.getNextFrame()).image;
    try {
      _checkSourceSize(decoded.width, decoded.height);
      if (!thumbnail &&
          (mode == CosmeticMode.binsFull || mode == CosmeticMode.binsSingle)) {
        final visible = await catcherBinVisibleBounds(decoded);
        final placement = binAdjustment.destination(visible);
        final prepared = await drawCatcherBin(decoded, visible, placement);
        try {
          final encoded = await _encode(prepared, true);
          return ProcessedCosmeticImage(
            encoded.$1,
            const CosmeticDimensions(
              CatcherBinPlacement.classicCanvas,
              CatcherBinPlacement.classicCanvas,
            ),
            encoded.$2,
            true,
            header,
            visibleBounds: visible,
            placementBounds: placement,
          );
        } finally {
          prepared.dispose();
        }
      }
      if (!thumbnail &&
          mode.requiresAlpha &&
          !await _hasTransparency(decoded)) {
        throw const FormatException(
          'Use source artwork with a transparent background.',
        );
      }
      final overlay = !thumbnail && mode == CosmeticMode.mascotOverlay;
      if (overlay && (decoded.width != 980 || decoded.height != 1220)) {
        throw const FormatException(
          'Keep the original 980 × 1220 Shelly overlay canvas.',
        );
      }
      final ratio = mode == CosmeticMode.portrait && !thumbnail
          ? 1.0
          : cropRatio;
      final sprite = !thumbnail && mode == CosmeticMode.mascotSprite;
      final frame = !thumbnail && mode == CosmeticMode.frame;
      final sourceRect = sprite
          ? await catcherBinVisibleBounds(decoded, subject: 'mascot')
          : !overlay &&
                ratio != null &&
                ratio.isFinite &&
                ratio >= .4 &&
                ratio <= 2.5
          ? _zoomCrop(
              cosmeticCrop(decoded.width, decoded.height, ratio, focus),
              decoded.width,
              decoded.height,
              zoom,
              focus,
            )
          : ui.Rect.fromLTWH(
              0,
              0,
              decoded.width.toDouble(),
              decoded.height.toDouble(),
            );
      final square = thumbnail || mode == CosmeticMode.frame;
      final limit = thumbnail
          ? 384
          : educationalScene
          ? 960
          : switch (mode) {
              CosmeticMode.portrait => 512,
              CosmeticMode.frame => 768,
              CosmeticMode.mascotOverlay || CosmeticMode.mascotSprite => 1220,
              _ => trustedPng ? 864 : 1600,
            };
      final longest = math.max(sourceRect.width, sourceRect.height);
      final scale = math.min(1.0, limit / longest);
      final width = math.max(1, (sourceRect.width * scale).round());
      final height = math.max(1, (sourceRect.height * scale).round());
      final side = math.max(width, height);
      if (sprite &&
          (sourceRect.width / sourceRect.height < .35 ||
              sourceRect.width / sourceRect.height > 1.45)) {
        throw const FormatException('Use a complete upright mascot sprite.');
      }
      final result = await _render(
        decoded,
        sourceRect,
        sprite
            ? 980
            : square
            ? side
            : width,
        sprite
            ? 1220
            : square
            ? side
            : height,
        sprite,
        scaleFactor: sprite || frame
            ? zoom.clamp(.7, 1.0) * (sprite ? .94 : 1)
            : 1,
        position: sprite || frame ? focus : null,
      );
      try {
        final transparent = await _hasTransparency(result);
        final encoded = await _encode(result, transparent || trustedPng);
        if (!thumbnail && !educationalScene) {
          final issue = await validateShopArtwork(
            encoded.$1,
            png: encoded.$2 == 'image/png',
            type: _assetCategory(mode),
            mascotOverlay: overlay,
          );
          if (issue != null) throw FormatException(issue);
        }
        if (educationalScene && encoded.$1.length > cosmeticOutputLimit) {
          throw const FormatException('Prepared artwork exceeds 3 MB.');
        }
        return ProcessedCosmeticImage(
          encoded.$1,
          CosmeticDimensions(result.width, result.height),
          encoded.$2,
          transparent,
          header,
          scenery:
              !thumbnail &&
                  (mode == CosmeticMode.catcherScenery ||
                      mode == CosmeticMode.mazeScenery ||
                      mode == CosmeticMode.banner)
              ? await _sampleScenery(result)
              : null,
        );
      } finally {
        result.dispose();
      }
    } on FormatException {
      rethrow;
    } on Object {
      throw const FormatException(
        'Unable to process this image. Re-export it as a still PNG or JPEG.',
      );
    } finally {
      decoded.dispose();
    }
  } finally {
    codec.dispose();
  }
}

Future<({String accent, bool busy})?> _sampleScenery(ui.Image image) async {
  final pixels = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (pixels == null) return null;
  var red = 0, green = 0, blue = 0, samples = 0, dark = 0, bright = 0;
  for (var row = 0; row < 7; row++) {
    for (var column = 0; column < 7; column++) {
      final x = (column * 2 + 1) * image.width ~/ 14;
      final y = (row * 2 + 1) * image.height ~/ 14;
      final offset = (y * image.width + x) * 4;
      if (pixels.getUint8(offset + 3) < 224) continue;
      final r = pixels.getUint8(offset);
      final g = pixels.getUint8(offset + 1);
      final b = pixels.getUint8(offset + 2);
      final luma = (r * 213 + g * 715 + b * 72) ~/ 1000;
      if (luma < 66) dark++;
      if (luma > 175) bright++;
      red += r;
      green += g;
      blue += b;
      samples++;
    }
  }
  if (samples == 0) return null;
  final color = [
    red,
    green,
    blue,
  ].map((value) => (value ~/ samples).toRadixString(16).padLeft(2, '0')).join();
  return (
    accent: '#$color',
    busy:
        bright > samples * .33 ||
        (bright > samples * .12 && dark > samples * .12),
  );
}

ui.Rect _zoomCrop(
  ui.Rect crop,
  int sourceWidth,
  int sourceHeight,
  double zoom,
  ui.Offset focus,
) {
  final scale = zoom.clamp(1.0, 2.5);
  final width = crop.width / scale;
  final height = crop.height / scale;
  return ui.Rect.fromLTWH(
    (sourceWidth - width) * focus.dx.clamp(0.0, 1.0),
    (sourceHeight - height) * focus.dy.clamp(0.0, 1.0),
    width,
    height,
  );
}

Future<ui.Image> _render(
  ui.Image image,
  ui.Rect source,
  int width,
  int height,
  bool bottom, {
  double scaleFactor = 1,
  ui.Offset? position,
}) async {
  final scale =
      math.min(width / source.width, height / source.height) * scaleFactor;
  final size = ui.Size(source.width * scale, source.height * scale);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    source,
    ui.Rect.fromLTWH(
      (width - size.width) * (position?.dx ?? .5),
      (height - size.height) *
          (bottom ? .5 + (position?.dy ?? .5) / 2 : position?.dy ?? .5),
      size.width,
      size.height,
    ),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}

Future<bool> _hasTransparency(ui.Image image) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    const ui.Rect.fromLTWH(0, 0, 64, 64),
    ui.Paint(),
  );
  final picture = recorder.endRecording();
  try {
    final sample = await picture.toImage(64, 64);
    try {
      final pixels = (await sample.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      for (var i = 3; i < pixels.lengthInBytes; i += 4) {
        if (pixels.getUint8(i) < 250) return true;
      }
      return false;
    } finally {
      sample.dispose();
    }
  } finally {
    picture.dispose();
  }
}

/// Composite a distinct Shop thumbnail from the order selected by the caller.
/// A grid is used for a bin set, while the mascot uses two aligned layers.
Future<ProcessedCosmeticImage> composeCosmeticThumbnail(
  List<Uint8List> layers, {
  bool grid = false,
  bool binCollection = false,
  bool trustedPng = false,
}) async {
  if (layers.isEmpty || layers.length > 4) {
    throw const FormatException('Select artwork first.');
  }
  if (binCollection && (!grid || layers.length != binSlots.length)) {
    throw const FormatException(
      'A bin collection thumbnail requires all four resolved assets.',
    );
  }
  final images = <ui.Image>[];
  try {
    for (final bytes in layers) {
      inspectCosmeticSource(bytes);
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 384,
        allowUpscaling: false,
      );
      try {
        images.add((await codec.getNextFrame()).image);
      } finally {
        codec.dispose();
      }
    }
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (var i = 0; i < images.length; i++) {
      final image = images[i];
      final side = grid ? 192.0 : 384.0;
      final scale =
          (binCollection ? side - 20 : side) /
          math.max(image.width, image.height);
      final width = image.width * scale;
      final height = image.height * scale;
      canvas.drawImageRect(
        image,
        ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        ui.Rect.fromLTWH(
          (grid ? (i % 2) * side : 0) + (side - width) / 2,
          (grid ? (i ~/ 2) * side : 0) + (side - height) / 2,
          width,
          height,
        ),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    }
    final picture = recorder.endRecording();
    try {
      final result = await picture.toImage(384, 384);
      try {
        final alpha = await _hasTransparency(result);
        final encoded = await _encode(result, alpha || trustedPng);
        return ProcessedCosmeticImage(
          encoded.$1,
          const CosmeticDimensions(384, 384),
          encoded.$2,
          alpha,
          inspectCosmeticSource(layers.last),
        );
      } finally {
        result.dispose();
      }
    } finally {
      picture.dispose();
    }
  } finally {
    for (final image in images) {
      image.dispose();
    }
  }
}

Future<(Uint8List, String)> _encode(ui.Image image, bool transparent) async {
  if (!transparent) {
    final compressed = await encodeCosmeticWebp(image);
    if (compressed != null && compressed.length <= cosmeticOutputLimit) {
      return (compressed, 'image/webp');
    }
  }
  final buffer = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  if (buffer.lengthInBytes > cosmeticOutputLimit) {
    throw const FormatException(
      'The processed asset exceeds 3 MiB. Try a smaller image.',
    );
  }
  return (
    buffer.buffer.asUint8List(buffer.offsetInBytes, buffer.lengthInBytes),
    'image/png',
  );
}

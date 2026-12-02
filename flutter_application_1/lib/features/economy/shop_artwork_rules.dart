import 'dart:typed_data';
import 'dart:ui';

Future<String?> validateShopArtwork(
  Uint8List bytes, {
  required bool png,
  String? type,
  bool binSprite = false,
  bool mascotOverlay = false,
}) async {
  if (bytes.length > 3 * 1024 * 1024) return 'Images must be 3 MB or smaller.';
  final needsAlpha =
      type == 'avatarBorder' || type == 'mascotOutfit' || binSprite;
  if (needsAlpha && !png) return 'Use a transparent PNG for this artwork.';
  final buffer = await ImmutableBuffer.fromUint8List(bytes);
  late final Codec codec;
  try {
    codec = await instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        final error = _validateDimensions(
          width,
          height,
          type,
          binSprite,
          mascotOverlay,
        );
        if (error != null) throw FormatException(error);
        return const TargetImageSize(width: 64, height: 64);
      },
    );
  } on FormatException catch (error) {
    return error.message;
  }
  try {
    final decoded = (await codec.getNextFrame()).image;
    try {
      if (!needsAlpha) return null;
      final frame = type == 'avatarBorder';
      final overlay = type == 'mascotOutfit' && mascotOverlay;
      final pixels = await decoded.toByteData(format: ImageByteFormat.rawRgba);
      if (pixels == null) {
        return 'The PNG transparency could not be checked.';
      }
      var clear = 0;
      var visible = 0;
      var clearCenter = 0;
      var faceCoverage = 0;
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 64; x++) {
          final pixel =
              (y * decoded.height ~/ 64) * decoded.width +
              x * decoded.width ~/ 64;
          final alpha = pixels.getUint8(pixel * 4 + 3);
          if (alpha < 24) {
            clear++;
            if (x >= 16 && x < 48 && y >= 16 && y < 48) clearCenter++;
          }
          if (alpha > 128) visible++;
          if (overlay &&
              x >= 28 &&
              x < 49 &&
              y >= 11 &&
              y < 23 &&
              alpha >= 24) {
            faceCoverage++;
          }
        }
      }
      if (clear < (overlay ? 1024 : 256) || visible < 100) {
        return 'Keep part of the canvas transparent and include visible artwork.';
      }
      if (frame && clearCenter < 950) {
        return 'Keep the center clear so the avatar shows through.';
      }
      if (faceCoverage > 12) {
        return 'Keep Shelly’s eyes and mouth clear in the outfit layer.';
      }
      return null;
    } finally {
      decoded.dispose();
    }
  } finally {
    codec.dispose();
  }
}

String? _validateDimensions(
  int w,
  int h,
  String? type,
  bool binSprite,
  bool mascotOverlay,
) {
  if (w > 4096 || h > 4096) {
    return 'Images must be at most 4096 pixels per side.';
  }
  if (type == null) return null;
  final ratio = w / h;
  if (!binSprite &&
      (type == 'catcherBackground' ||
          type == 'mazeTheme' ||
          type == 'profileBanner')) {
    return w < 320 || h < 320
        ? 'Use an image at least 320 pixels on each side.'
        : null;
  }
  final frame = type == 'avatarBorder';
  final mascot = type == 'mascotOutfit';
  final overlay = mascot && mascotOverlay;
  if (overlay && (w != 980 || h != 1220)) {
    return 'Use the 980 × 1220 Shelly template and keep the canvas size.';
  }
  if ((frame || type == 'playerAvatar') && (w != h || w < 256)) {
    return 'Use a square image at least 256 × 256.';
  }
  if (mascot &&
      !overlay &&
      (w < 256 || h < 320 || ratio < .55 || ratio > 1.15)) {
    return 'Use a portrait mascot sprite at least 256 × 320.';
  }
  if (binSprite && (w < 160 || h < 160 || ratio < .55 || ratio > 1.4)) {
    return 'Use a bin sprite at least 160 × 160, with room for the full bin.';
  }
  return null;
}

import 'dart:math' as math;
import 'dart:typed_data';

/// Translates texture into paint-like color planes while keeping the source
/// silhouette, pigment relationships and contrasting specimen details.
void illustrateWaste(
  Uint8List rgba,
  int width,
  int height, {
  required bool straightAlpha,
}) {
  final count = width * height;
  final rgb = Float32List(count * 3);
  for (var i = 0; i < count; i++) {
    final alpha = rgba[4 * i + 3];
    if (alpha == 0) continue;
    final scale = straightAlpha ? 1.0 : 255 / alpha;
    for (var channel = 0; channel < 3; channel++) {
      rgb[3 * i + channel] = rgba[4 * i + channel] * scale;
    }
  }

  final radius = (math.max(width, height) / 100).round().clamp(2, 5);
  final horizontal = _smooth(rgb, rgba, width, height, radius, vertical: false);
  final painted = _smooth(
    horizontal,
    rgba,
    width,
    height,
    radius,
    vertical: true,
  );
  for (var i = 0; i < count; i++) {
    final alpha = rgba[4 * i + 3];
    if (alpha < 20) continue;
    final at = 3 * i;
    final luminance =
        .2126 * painted[at] + .7152 * painted[at + 1] + .0722 * painted[at + 2];
    final band = (luminance / 28).round() * 28.0;
    final light = 128 + (luminance - 128) * .32 + (band - 128) * .74;
    final x = i % width;
    final y = i ~/ width;
    final contour =
        x < 2 ||
        x > width - 3 ||
        y < 2 ||
        y > height - 3 ||
        rgba[4 * (i - 2) + 3] < 64 ||
        rgba[4 * (i + 2) + 3] < 64 ||
        rgba[4 * (i - 2 * width) + 3] < 64 ||
        rgba[4 * (i + 2 * width) + 3] < 64;
    final storage = straightAlpha ? 1.0 : alpha / 255;
    for (var channel = 0; channel < 3; channel++) {
      final smoothed = painted[at + channel];
      final detail = (rgb[at + channel] - smoothed).clamp(-35, 35) * .18;
      final color = light + (smoothed - luminance) * 1.21 + detail;
      rgba[4 * i + channel] =
          ((color - (contour ? 16 : 0)).clamp(0, 255) * storage).round();
    }
  }
}

Float32List _smooth(
  Float32List rgb,
  Uint8List rgba,
  int width,
  int height,
  int radius, {
  required bool vertical,
}) {
  final result = Float32List(rgb.length);
  final stride = vertical ? width : 1;
  final length = vertical ? height : width;
  for (var i = 0; i < width * height; i++) {
    if (rgba[4 * i + 3] == 0) continue;
    final at = 3 * i;
    final position = vertical ? i ~/ width : i % width;
    var red = 0.0, green = 0.0, blue = 0.0, total = 0.0;
    final lower = math.max(-radius, -position);
    final upper = math.min(radius, length - position - 1);
    for (var step = lower; step <= upper; step++) {
      final sample = i + step * stride;
      final alpha = rgba[4 * sample + 3];
      if (alpha < 20 && step != 0) continue;
      final from = 3 * sample;
      final dr = rgb[from] - rgb[at];
      final dg = rgb[from + 1] - rgb[at + 1];
      final db = rgb[from + 2] - rgb[at + 2];
      final distance = (dr * dr + dg * dg + db * db) / 3600;
      final weight =
          alpha / ((1 + distance * distance) * (1 + step.abs() * .24));
      red += rgb[from] * weight;
      green += rgb[from + 1] * weight;
      blue += rgb[from + 2] * weight;
      total += weight;
    }
    result[at] = red / total;
    result[at + 1] = green / total;
    result[at + 2] = blue / total;
  }
  return result;
}

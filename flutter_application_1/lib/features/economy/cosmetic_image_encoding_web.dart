import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui';

import 'package:web/web.dart' as web;

Future<Uint8List?> encodeCosmeticWebp(Image image) async {
  final bytes = await image.toByteData(format: ImageByteFormat.rawStraightRgba);
  if (bytes == null) return null;
  final canvas = web.HTMLCanvasElement()
    ..width = image.width
    ..height = image.height;
  try {
    final context = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (context == null) return null;
    final pixels = bytes.buffer.asUint8ClampedList(
      bytes.offsetInBytes,
      bytes.lengthInBytes,
    );
    context.putImageData(
      web.ImageData(pixels.toJS, image.width, image.height.toJS),
      0,
      0,
    );
    final blob = Completer<web.Blob?>();
    canvas.toBlob(
      ((web.Blob? result) => blob.complete(result)).toJS,
      'image/webp',
      .82.toJS,
    );
    final encoded = await blob.future;
    if (encoded == null || encoded.type != 'image/webp') return null;
    return (await encoded.arrayBuffer().toDart).toDart.asUint8List();
  } on Object {
    return null;
  } finally {
    canvas.width = canvas.height = 0;
  }
}

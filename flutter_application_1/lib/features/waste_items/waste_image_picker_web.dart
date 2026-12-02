import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<String?> pickWasteImage({int maxBytes = 3 * 1024 * 1024}) async {
  final result = Completer<String?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/png,image/jpeg,image/webp';
  input.addEventListener(
    'cancel',
    ((web.Event _) {
      result.complete();
    }).toJS,
  );
  input.addEventListener(
    'change',
    ((web.Event _) {
      final file = input.files?.item(0);
      if (file == null) {
        result.complete();
        return;
      }
      if (!const {
            'image/png',
            'image/jpeg',
            'image/webp',
          }.contains(file.type) ||
          file.size > maxBytes) {
        result.completeError(
          FormatException(
            'Choose a PNG, JPEG, or WebP image up to ${maxBytes ~/ (1024 * 1024)} MiB.',
          ),
        );
        return;
      }
      final reader = web.FileReader();
      reader.addEventListener(
        'load',
        ((web.Event _) {
          result.complete((reader.result as JSString).toDart);
        }).toJS,
      );
      reader.addEventListener(
        'error',
        ((web.Event _) {
          result.completeError(
            const FormatException('This image could not be read.'),
          );
        }).toJS,
      );
      reader.readAsDataURL(file);
    }).toJS,
  );
  input.click();
  return result.future;
}

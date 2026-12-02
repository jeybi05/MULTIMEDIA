import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

Widget cosmeticDropTarget({
  Key? key,
  required int maxBytes,
  required void Function(Uint8List bytes) onDrop,
  required void Function(String message) onError,
}) => SizedBox(
  key: key,
  height: 48,
  child: HtmlElementView.fromTagName(
    tagName: 'div',
    onElementCreated: (element) {
      final target = element as web.HTMLDivElement;
      target
        ..textContent = 'Drop one PNG, JPEG or WebP here'
        ..setAttribute('aria-label', 'Optional image drop area');
      target.style.cssText =
          'box-sizing:border-box; height:100%; display:grid; place-items:center; '
          'border:1px dashed #629782; background:#eef7f2; color:#225943; '
          'border-radius:10px; font:14px system-ui; text-align:center;';
      target.addEventListener(
        'dragover',
        ((web.Event event) {
          event.preventDefault();
          (event as web.DragEvent).dataTransfer?.dropEffect = 'copy';
        }).toJS,
      );
      target.addEventListener(
        'drop',
        ((web.Event event) {
          event.preventDefault();
          final files = (event as web.DragEvent).dataTransfer?.files;
          final file = files?.item(0);
          if (file == null || files?.length != 1) {
            onError('Drop one image at a time.');
            return;
          }
          if (file.size > maxBytes) {
            onError(
              'Choose a source image up to ${maxBytes ~/ (1024 * 1024)} MiB.',
            );
            return;
          }
          file.arrayBuffer().toDart.then(
            (buffer) => onDrop(buffer.toDart.asUint8List()),
            onError: (Object error, StackTrace stack) =>
                onError('The dropped image could not be read.'),
          );
        }).toJS,
      );
    },
  ),
);

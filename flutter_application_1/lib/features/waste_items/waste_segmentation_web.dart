import 'dart:js_interop';
import 'dart:typed_data';

@JS('ecosortFindWasteObjects')
external JSPromise<JSArray<JSUint8Array>> _findObjects(JSUint8Array source);

Future<List<Uint8List>> findBrowserWasteObjects(Uint8List source) async =>
    (await _findObjects(
      source.toJS,
    ).toDart).toDart.map((bytes) => bytes.toDart).toList(growable: false);

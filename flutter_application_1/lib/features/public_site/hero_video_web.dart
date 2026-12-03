import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

@JS('createEcoSortHeroVideo')
external _Media _createHeroVideo(
  web.HTMLElement element,
  JSFunction onFailure,
  JSFunction onEnded,
);

extension type _Media(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> get ready;
  external void reveal();
  external JSPromise<JSBoolean> play();
  external void dispose();
}

class HeroVideo {
  HeroVideo({required this.onFailure, required this.onEnded});

  static const supported = true;
  final VoidCallback onFailure;
  final VoidCallback onEnded;
  final _ready = Completer<bool>();
  _Media? _media;
  bool _disposed = false;

  Future<bool> get ready => _ready.future;

  late final Widget view = HtmlElementView.fromTagName(
    key: GlobalKey(),
    tagName: 'div',
    onElementCreated: (element) => _attach(element as web.HTMLElement),
  );

  Future<void> _attach(web.HTMLElement element) async {
    if (_disposed) return;
    var available = false;
    try {
      final media = _createHeroVideo(element, onFailure.toJS, onEnded.toJS);
      _media = media;
      available = (await media.ready.toDart).toDart;
    } catch (_) {
      // The supplied static mascot is the fallback for missing media or APIs.
    }
    if (!_ready.isCompleted) _ready.complete(available && !_disposed);
  }

  void reveal() => _media?.reveal();

  Future<bool> play() async {
    final media = _media;
    return media != null && !_disposed && (await media.play().toDart).toDart;
  }

  void dispose() {
    _disposed = true;
    _media?.dispose();
    _media = null;
    if (!_ready.isCompleted) _ready.complete(false);
  }
}

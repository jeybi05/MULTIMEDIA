import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

@JS('createEcoSortHeroVideo')
external _Media createHeroVideo(
  web.HTMLElement element,
  JSFunction onFailure,
  JSFunction onThumbsUp,
);

extension type _Media(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> get ready;
  external void reveal();
  external JSPromise<JSBoolean> play();
  external void dispose();
}

class HeroVideo {
  HeroVideo({required VoidCallback onFailure, required VoidCallback onThumbsUp})
    : _onFailure = onFailure,
      _onThumbsUp = onThumbsUp;

  static const supported = true;
  final VoidCallback _onFailure;
  final VoidCallback _onThumbsUp;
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
      final media = createHeroVideo(element, _onFailure.toJS, _onThumbsUp.toJS);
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

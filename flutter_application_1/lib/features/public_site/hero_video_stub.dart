import 'package:flutter/widgets.dart';

class HeroVideo {
  HeroVideo({
    required VoidCallback onFailure,
    required VoidCallback onThumbsUp,
  });

  static const supported = false;
  Future<bool> get ready async => false;
  Widget get view => const SizedBox.shrink();
  void reveal() {}
  Future<bool> play() async => false;
  void dispose() {}
}

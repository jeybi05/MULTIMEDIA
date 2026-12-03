import 'package:flutter/widgets.dart';

class GameplayVideo extends StatelessWidget {
  const GameplayVideo({
    super.key,
    required this.clip,
    required this.autoplay,
    required this.onEnded,
    required this.fallback,
  });

  final String clip;
  final bool autoplay;
  final VoidCallback onEnded;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => fallback;
}

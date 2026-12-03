import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

class GameplayVideo extends StatefulWidget {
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
  State<GameplayVideo> createState() => _GameplayVideoState();
}

class _GameplayVideoState extends State<GameplayVideo> {
  web.HTMLVideoElement? _video;
  StreamSubscription<web.Event>? _ended;
  StreamSubscription<web.Event>? _error;
  StreamSubscription<web.Event>? _metadata;
  StreamSubscription<web.Event>? _timeUpdate;
  bool _failed = false;
  double _duration = 0;
  int _position = 0;

  String _formatTime(num seconds) {
    final whole = seconds.floor();
    return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _chooseTime() async {
    final video = _video;
    final duration = _duration;
    if (video == null || duration <= 0) return;

    final resume = !video.paused;
    video.pause();
    var target = video.currentTime.clamp(0.0, duration);
    final selected = await showDialog<double>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Jump to time'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${_formatTime(target)} / ${_formatTime(duration)}'),
              Slider(
                value: target,
                max: duration,
                onChanged: (value) => update(() => target = value),
                semanticFormatterCallback: _formatTime,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, duration),
              child: const Text('Next game'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, target),
              child: const Text('Jump'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || _failed) return;
    if (selected != null) {
      if (selected >= duration) {
        widget.onEnded();
        return;
      }
      video.currentTime = selected;
    }
    if (!resume) return;
    try {
      await video.play().toDart;
    } on Object {
      // The browser's Play button remains available if playback is blocked.
    }
  }

  @override
  void dispose() {
    _ended?.cancel();
    _error?.cancel();
    _metadata?.cancel();
    _timeUpdate?.cancel();
    _video?.pause();
    _video?.removeAttribute('src');
    _video?.load();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.fallback;

    return Column(
      children: [
        Expanded(child: _player),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _duration > 0 ? _chooseTime : null,
            icon: const Icon(Icons.schedule_outlined),
            label: Text(
              '${_formatTime(_position)} / ${_formatTime(_duration)}',
              semanticsLabel:
                  'Jump to time, ${_formatTime(_position)} of '
                  '${_formatTime(_duration)}',
            ),
          ),
        ),
      ],
    );
  }

  late final _player = HtmlElementView.fromTagName(
    tagName: 'video',
    onElementCreated: (element) {
      if (!mounted) return;
      final video = element as web.HTMLVideoElement;
      _video = video;
      video
        ..controls = true
        ..muted = true
        ..autoplay = widget.autoplay
        ..playsInline = true
        ..preload = 'metadata'
        ..setAttribute('aria-label', 'EcoSort gameplay')
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'contain'
        ..style.backgroundColor = '#102e25'
        ..style.borderRadius = '19px';
      _ended = video.onEnded.listen((_) => widget.onEnded());
      _error = video.onError.listen((_) {
        if (mounted) setState(() => _failed = true);
      });
      _metadata = video.onLoadedMetadata.listen((_) {
        final duration = video.duration;
        if (mounted && duration.isFinite) {
          setState(() => _duration = duration);
        }
      });
      _timeUpdate = video.onTimeUpdate.listen((_) {
        final position = video.currentTime.floor();
        if (mounted && position != _position) {
          setState(() => _position = position);
        }
      });
      video.src = 'gameplay/${widget.clip}.mp4?v=2';
      video
        ..defaultPlaybackRate = 1.15
        ..playbackRate = 1.15;
    },
  );
}

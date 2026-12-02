part of '../../main.dart';

class WasteSpriteWorkbench extends StatefulWidget {
  const WasteSpriteWorkbench({
    super.key,
    required this.photo,
    required this.info,
    this.database,
  });

  final Uint8List photo;
  final CosmeticSourceInfo info;
  final SupabaseClient? database;

  @override
  State<WasteSpriteWorkbench> createState() => _WasteSpriteWorkbenchState();
}

class _WasteSpriteWorkbenchState extends State<WasteSpriteWorkbench> {
  List<Offset> _outline = [];
  Uint8List? _sprite;
  Uint8List? _thumbnail;
  String? _error;
  bool _busy = true;
  bool _tracing = false;
  int? _tracePointer;
  double _padding = 20;
  double _preparedPadding = 20;
  Timer? _paddingUpdate;
  bool _draggingPadding = false;
  bool _stylized = true;
  List<Uint8List> _objects = [];
  Uint8List? _selection;

  Uri? get _segmenter {
    const value = String.fromEnvironment('ECOSORT_WASTE_SEGMENTER_URL');
    final url = Uri.tryParse(value);
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.hasFragment ||
        url.hasQuery) {
      return null;
    }
    return url;
  }

  Future<void> _findObjects() async {
    final session = widget.database?.auth.currentSession;
    final endpoint = _segmenter;
    if (endpoint == null || session == null || _busy) return;
    setState(() {
      _busy = true;
      _sprite = null;
      _selection = null;
      _outline = [];
      _objects = [];
      _tracing = false;
      _tracePointer = null;
      _error = null;
    });
    final client = http.Client();
    try {
      final request = http.Request('POST', endpoint)
        ..followRedirects = false
        ..headers['Authorization'] = 'Bearer ${session.accessToken}'
        ..headers['Content-Type'] = widget.info.mimeType
        ..bodyBytes = widget.photo;
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode != 200) {
        throw const FormatException(
          'Object detection is unavailable. Try again or trace the item.',
        );
      }
      final bytes = BytesBuilder();
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 15),
      )) {
        if (bytes.length + chunk.length > 8 * 1024 * 1024) {
          throw const FormatException(
            'Object detection returned too much image data.',
          );
        }
        bytes.add(chunk);
      }
      final responseBody = jsonDecode(utf8.decode(bytes.takeBytes()));
      if (responseBody case {'objects': final List<dynamic> objects}
          when objects.isNotEmpty && objects.length <= 5) {
        final cutouts = <Uint8List>[];
        for (final object in objects) {
          if (object is! String) {
            throw const FormatException('Invalid object preview.');
          }
          final cutout = base64Decode(object);
          final info = inspectCosmeticSource(cutout);
          if (info.mimeType != 'image/png' ||
              info.size.width > 512 ||
              info.size.height > 512) {
            throw const FormatException('Invalid object preview.');
          }
          cutouts.add(cutout);
        }
        if (mounted) setState(() => _objects = cutouts);
      } else {
        throw const FormatException(
          'No candidate cutouts found. Trace the item or use another photo.',
        );
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) {
        setState(
          () => _error =
              'Could not reach object detection. Try again or trace the item.',
        );
      }
    } finally {
      client.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_detectInBrowser());
    });
  }

  Future<void> _detectInBrowser() async {
    setState(() {
      _busy = true;
      _tracing = false;
      _tracePointer = null;
      _outline = [];
      _selection = null;
      _objects = [];
      _sprite = null;
      _error = null;
    });
    try {
      final detected = await findBrowserWasteObjects(widget.photo);
      if (!mounted) return;
      if (detected.isNotEmpty) {
        _objects = detected;
        _selection = detected.first;
      }
    } on Object {
      // Local preparation remains available if browser inference fails.
    }
    if (mounted) await _prepare();
  }

  @override
  void dispose() {
    _paddingUpdate?.cancel();
    super.dispose();
  }

  void _changePadding(double value) {
    setState(() => _padding = value);
    _paddingUpdate?.cancel();
    if (!_draggingPadding && _sprite != null && _padding != _preparedPadding) {
      _paddingUpdate = Timer(const Duration(milliseconds: 250), () {
        unawaited(_prepare(keepPreview: true));
      });
    }
  }

  Future<void> _prepare({bool keepPreview = false}) async {
    _paddingUpdate?.cancel();
    final padding = _padding;
    setState(() {
      _busy = true;
      if (!keepPreview) _sprite = null;
      _error = null;
    });
    try {
      final sprite = await prepareWasteSprite(
        _selection ?? widget.photo,
        outline: _outline,
        padding: padding,
        stylized: _stylized,
      );
      final thumbnail = await wasteSpriteThumbnail(sprite);
      if (mounted) {
        setState(() {
          _sprite = sprite;
          _thumbnail = thumbnail;
          _preparedPadding = padding;
        });
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _sprite = null;
          _error = error.message;
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _sprite = null;
          _error = 'Could not process this image. Try another photo.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Offset _point(Offset position, Size size) => Offset(
    (position.dx / size.width).clamp(0.0, 1.0),
    (position.dy / size.height).clamp(0.0, 1.0),
  );

  Widget _source() => LayoutBuilder(
    builder: (context, constraints) {
      final aspect = widget.info.size.width / widget.info.size.height;
      final width = math.min(constraints.maxWidth, 260 * aspect);
      final size = Size(width, width / aspect);
      final photo = CustomPaint(
        foregroundPainter: _WasteOutlinePainter(List.of(_outline)),
        child: Image.memory(
          widget.photo,
          width: size.width,
          height: size.height,
          fit: BoxFit.fill,
          semanticLabel: 'Original specimen photo',
          errorBuilder: (_, _, _) => SizedBox(
            width: size.width,
            height: size.height,
            child: const Icon(Icons.broken_image_outlined),
          ),
        ),
      );
      if (!_tracing || _busy) return Center(child: photo);
      return Center(
        child: MouseRegion(
          cursor: SystemMouseCursors.precise,
          child: RawGestureDetector(
            // Tracing takes priority over vertical scroll only on the photo.
            gestures: {
              EagerGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                    EagerGestureRecognizer.new,
                    (_) {},
                  ),
            },
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                if (_tracePointer != null || event.buttons != 1) return;
                _paddingUpdate?.cancel();
                setState(() {
                  _tracePointer = event.pointer;
                  _outline = [_point(event.localPosition, size)];
                  _sprite = null;
                  _error = null;
                });
              },
              onPointerMove: (event) {
                if (_tracePointer != event.pointer || _outline.length >= 2048) {
                  return;
                }
                final next = _point(event.localPosition, size);
                if ((next - _outline.last).distance > .002) {
                  setState(() => _outline.add(next));
                }
              },
              onPointerUp: (event) {
                if (_tracePointer != event.pointer) return;
                _tracePointer = null;
                if (_outline.length >= 3) {
                  unawaited(_prepare());
                } else {
                  setState(() {
                    _outline = [];
                    _error = 'Hold and drag around one object on the original photo.';
                  });
                }
              },
              onPointerCancel: (event) {
                if (_tracePointer != event.pointer) return;
                setState(() {
                  _tracePointer = null;
                  _outline = [];
                });
              },
              child: photo,
            ),
          ),
        ),
      );
    },
  );

  Widget _preview(Uint8List bytes, bool maze) => Column(
    spacing: 5,
    children: [
      Text(maze ? 'Maze tile' : 'Waste Catcher item'),
      Container(
        width: maze ? 48 : 60,
        height: maze ? 48 : 60,
        padding: EdgeInsets.all(maze ? 4 : 5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: maze ? const Color(0xff132f24) : const Color(0xff203b43),
          border: Border.all(color: const Color(0xff84ab9f)),
        ),
        child: Image.memory(
          bytes,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Prepare waste specimen'),
    content: SizedBox(
      width: 640,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Automatic cutout')),
                ButtonSegment(value: true, label: Text('Trace object')),
              ],
              selected: {_tracing},
              onSelectionChanged: _busy
                  ? null
                  : (settings) {
                      if (!settings.single) {
                        unawaited(_detectInBrowser());
                      } else {
                        setState(() {
                          _tracing = true;
                          _selection = null;
                          _objects = [];
                          _outline = [];
                          _sprite = null;
                          _error = null;
                        });
                      }
                    },
            ),
            if (_segmenter != null &&
                widget.database?.auth.currentSession != null)
              OutlinedButton.icon(
                onPressed: _busy ? null : _findObjects,
                icon: const Icon(Icons.search),
                label: const Text('Find objects on the EcoSort server'),
              ),
            if (_objects.isNotEmpty) ...[
              const Text('Choose the cutout that shows the intended specimen.'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (index, object) in _objects.indexed)
                    ChoiceChip(
                      label: Text('Object ${index + 1}'),
                      avatar: Image.memory(object, width: 24, height: 24),
                      selected: identical(_selection, object),
                      onSelected: _busy
                          ? null
                          : (_) {
                              _selection = object;
                              unawaited(_prepare());
                            },
                    ),
                ],
              ),
            ],
            if (_tracing)
              const Text(
                'Hold and drag around one object on the original photo. Release to preview the cutout. Drag again to redraw.',
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                final paneWidth = constraints.maxWidth >= 500
                    ? (constraints.maxWidth - 16) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 16,
                  runSpacing: 14,
                  children: [
                    SizedBox(
                      width: paneWidth,
                      child: Column(
                        spacing: 8,
                        children: [const Text('Original photo'), _source()],
                      ),
                    ),
                    SizedBox(
                      width: paneWidth,
                      child: Column(
                        spacing: 8,
                        children: [
                          const Text('Sprite preview'),
                          if (_sprite case final sprite?)
                            ClipRect(
                              child: Transform.scale(
                                scale:
                                    (384 - 2 * _padding) /
                                    (384 - 2 * _preparedPadding),
                                child: Image.memory(
                                  sprite,
                                  width: 170,
                                  height: 170,
                                  gaplessPlayback: true,
                                  semanticLabel: 'Transparent specimen sprite',
                                ),
                              ),
                            )
                          else
                            const SizedBox(
                              height: 80,
                              child: Icon(Icons.image_outlined),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            Row(
              children: [
                const Text('Padding'),
                Expanded(
                  child: Slider(
                    min: 8,
                    max: 56,
                    divisions: 12,
                    value: _padding,
                    label: '${_padding.round()} px',
                    onChangeStart: (_) {
                      _draggingPadding = true;
                      _paddingUpdate?.cancel();
                    },
                    onChanged: _busy ? null : _changePadding,
                    onChangeEnd: (_) {
                      _draggingPadding = false;
                      _changePadding(_padding);
                    },
                  ),
                ),
                Text('${_padding.round()} px'),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Illustrated sprite'),
              subtitle: const Text(
                'Smooths photo texture and defines edges while preserving the object’s shape and markings.',
              ),
              value: _stylized,
              onChanged: _busy
                  ? null
                  : (value) {
                      _stylized = value;
                      if (_sprite != null) {
                        unawaited(_prepare());
                      } else {
                        setState(() {});
                      }
                    },
            ),
            if (_sprite case final sprite?) ...[
              Text(
                '384 × 384 ${inspectCosmeticSource(sprite).mimeType.split('/').last.toUpperCase()} · ${(sprite.length / 1024).ceil()} KiB',
                textAlign: TextAlign.center,
              ),
              const Text('Representative Android display sizes'),
              Wrap(
                spacing: 24,
                alignment: WrapAlignment.center,
                children: [
                  _preview(sprite, false),
                  _preview(sprite, true),
                  if (_thumbnail case final thumbnail?)
                    Column(
                      spacing: 5,
                      children: [
                        const Text('Thumbnail'),
                        Image.memory(thumbnail, width: 44, height: 44),
                      ],
                    ),
                ],
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
            if (_error case final message?)
              Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      OutlinedButton(
        onPressed:
            _busy || _tracePointer != null || (_tracing && _outline.length < 3)
            ? null
            : _prepare,
        child: const Text('Prepare preview'),
      ),
      FilledButton(
        onPressed: _sprite == null || _busy || _preparedPadding != _padding
            ? null
            : () => Navigator.pop(context, _sprite),
        child: const Text('Use this sprite'),
      ),
    ],
  );
}

class _WasteOutlinePainter extends CustomPainter {
  const _WasteOutlinePainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()
      ..addPolygon([
        for (final p in points) Offset(p.dx * size.width, p.dy * size.height),
      ], true);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xff40e4ad),
    );
  }

  @override
  bool shouldRepaint(_WasteOutlinePainter oldDelegate) =>
      oldDelegate.points != points;
}

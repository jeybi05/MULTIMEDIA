part of '../../main.dart';

enum _EducationArtworkRole { question, specimen }

class _EducationArtwork {
  _EducationArtwork(this.image);

  final ProcessedCosmeticImage image;
  String? _url;

  Future<String> upload(SupabaseClient client) async => _url ??= client.storage
      .from('waste-catalog-images')
      .getPublicUrl(await _uploadEducationArtwork(client, image));
}

Future<String> _uploadEducationArtwork(
  SupabaseClient client,
  ProcessedCosmeticImage image,
) async {
  final user = client.auth.currentUser;
  if (user == null) {
    throw const FormatException('Sign in again before uploading.');
  }
  final path = '${user.id}/${_adminOperationId()}.${image.extension}';
  await client.storage
      .from('waste-catalog-images')
      .uploadBinary(
        path,
        image.bytes,
        fileOptions: FileOptions(contentType: image.mimeType, upsert: false),
      )
      .timeout(const Duration(seconds: 20));
  return path;
}

class _EducationArtworkField extends StatefulWidget {
  const _EducationArtworkField({
    required this.client,
    required this.role,
    required this.current,
    required this.staged,
    required this.onChange,
    this.enabled = true,
  });

  final SupabaseClient client;
  final _EducationArtworkRole role;
  final String current;
  final _EducationArtwork? staged;
  final ValueChanged<_EducationArtwork?> onChange;
  final bool enabled;

  @override
  State<_EducationArtworkField> createState() => _EducationArtworkFieldState();
}

class _EducationArtworkFieldState extends State<_EducationArtworkField> {
  bool _busy = false;
  String? _error;

  Future<void> _select([Uint8List? dropped]) async {
    if (_busy || !widget.enabled) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final source = dropped ?? await _pick();
      if (!mounted || source == null) return;
      final info = inspectCosmeticSource(source);
      final prepared = await showDialog<ProcessedCosmeticImage>(
        context: context,
        builder: (_) => _EducationArtworkPreview(
          source: source,
          info: info,
          role: widget.role,
          client: widget.client,
        ),
      );
      if (mounted && prepared != null) {
        widget.onChange(_EducationArtwork(prepared));
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) {
        setState(() => _error = 'Could not open the image. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List?> _pick() async {
    final file = await pickWasteImage(maxBytes: cosmeticSourceLimit);
    return file == null ? null : base64Decode(file.split(',').last);
  }

  @override
  Widget build(BuildContext context) {
    final staged = widget.staged;
    final enabled = widget.enabled && !_busy;
    return _AdminSurface(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (staged != null)
                  Image.memory(
                    staged.image.bytes,
                    width: 64,
                    height: 48,
                    fit: BoxFit.contain,
                  )
                else if (widget.current.isNotEmpty)
                  _WasteThumbnail(path: widget.current, size: 48),
                Text(
                  widget.role == _EducationArtworkRole.question
                      ? 'Question artwork'
                      : 'Specimen artwork',
                ),
                OutlinedButton.icon(
                  onPressed: enabled ? () => _select() : null,
                  icon: const Icon(Icons.upload_outlined),
                  label: Text(
                    staged != null || widget.current.isNotEmpty
                        ? 'Replace image'
                        : 'Upload image',
                  ),
                ),
                if (staged != null)
                  TextButton(
                    onPressed: enabled ? () => widget.onChange(null) : null,
                    child: const Text('Keep existing image'),
                  ),
              ],
            ),
            Text(
              staged == null
                  ? 'PNG, JPEG, or WebP · up to 8 MB'
                  : '${staged.image.size.width} × ${staged.image.size.height} · Ready to upload when saved',
              style: const TextStyle(color: _muted),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (enabled)
              cosmeticDropTarget(
                maxBytes: cosmeticSourceLimit,
                onDrop: (bytes) => unawaited(_select(bytes)),
                onError: (message) => setState(() => _error = message),
              ),
            if (_error case final message?)
              Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}

class _EducationArtworkPreview extends StatefulWidget {
  const _EducationArtworkPreview({
    required this.source,
    required this.info,
    required this.role,
    required this.client,
  });
  final Uint8List source;
  final CosmeticSourceInfo info;
  final _EducationArtworkRole role;
  final SupabaseClient client;

  @override
  State<_EducationArtworkPreview> createState() =>
      _EducationArtworkPreviewState();
}

class _EducationArtworkPreviewState extends State<_EducationArtworkPreview> {
  late bool _crop = widget.role == _EducationArtworkRole.question;
  late Future<ProcessedCosmeticImage> _preview = _process();
  Uint8List? _isolated;
  double _zoom = 1, _x = .5, _y = .5;

  Future<ProcessedCosmeticImage> _process() => processCosmeticImage(
    _isolated ?? widget.source,
    CosmeticMode.banner,
    educationalScene: true,
    cropRatio: _crop
        ? widget.role == _EducationArtworkRole.question
              ? 2.5
              : 1
        : null,
    zoom: _zoom,
    focus: Offset(_x, _y),
  );

  void _refresh() => setState(() => _preview = _process());

  @override
  Widget build(BuildContext context) {
    final question = widget.role == _EducationArtworkRole.question;
    return FutureBuilder<ProcessedCosmeticImage>(
      future: _preview,
      builder: (context, state) {
        final image = state.connectionState == ConnectionState.done
            ? state.data
            : null;
        return AlertDialog(
          scrollable: true,
          title: Text(
            question ? 'Prepare question artwork' : 'Prepare specimen artwork',
          ),
          content: SizedBox(
            width: 540,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                const Text('Original image'),
                SizedBox(
                  height: 120,
                  child: Image.memory(
                    widget.source,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const Center(child: Text('Image cannot be decoded')),
                  ),
                ),
                Text(
                  question
                      ? 'Eco Quiz scene preview'
                      : 'Eco Archive specimen preview',
                ),
                if (image != null)
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: question ? 298 : 180,
                        height: question ? 119 : 160,
                        child: ColoredBox(
                          color: question ? _adminRail : _adminTableHeader,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                image.bytes,
                                fit: question ? BoxFit.cover : BoxFit.contain,
                                alignment: question
                                    ? Alignment.centerRight
                                    : Alignment.center,
                              ),
                              if (question)
                                const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0x06061D26),
                                        Color(0xDC061D26),
                                      ],
                                      stops: [.10, 1],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else if (state.hasError)
                  Text(
                    state.error is FormatException
                        ? (state.error as FormatException).message
                        : 'Image processing failed. Try another file.',
                  )
                else
                  const LinearProgressIndicator(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    question ? 'Frame for the quiz scene' : 'Crop to square',
                  ),
                  value: _crop,
                  onChanged: (value) {
                    _crop = value;
                    _refresh();
                  },
                ),
                if (_crop) ...[
                  const Text('Zoom'),
                  Slider(
                    value: _zoom,
                    min: 1,
                    max: 2.5,
                    onChanged: (value) => setState(() => _zoom = value),
                    onChangeEnd: (_) => _refresh(),
                  ),
                  const Text('Horizontal focus'),
                  Slider(
                    value: _x,
                    onChanged: (value) => setState(() => _x = value),
                    onChangeEnd: (_) => _refresh(),
                  ),
                  const Text('Vertical focus'),
                  Slider(
                    value: _y,
                    onChanged: (value) => setState(() => _y = value),
                    onChangeEnd: (_) => _refresh(),
                  ),
                ],
                Wrap(
                  spacing: 8,
                  children: [
                    if (!question && image != null)
                      TextButton(
                        onPressed: () async {
                          final cutout = await showDialog<Uint8List>(
                            context: context,
                            builder: (_) => WasteSpriteWorkbench(
                              photo: widget.source,
                              info: widget.info,
                              database: widget.client,
                            ),
                          );
                          if (mounted && cutout != null) {
                            _isolated = cutout;
                            _crop = false;
                            _refresh();
                          }
                        },
                        child: const Text('Isolate specimen'),
                      ),
                    TextButton(
                      onPressed: () {
                        _isolated = null;
                        _crop = question;
                        _zoom = 1;
                        _x = _y = .5;
                        _refresh();
                      },
                      child: const Text('Reset adjustments'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: image == null
                  ? null
                  : () => Navigator.pop(context, image),
              child: const Text('Use this image'),
            ),
          ],
        );
      },
    );
  }
}

part of '../../main.dart';

class CosmeticArtworkDropTarget extends StatelessWidget {
  const CosmeticArtworkDropTarget({
    super.key,
    required this.onDrop,
    required this.onError,
  });

  final Future<void> Function(Uint8List) onDrop;
  final ValueChanged<String> onError;

  @override
  Widget build(BuildContext context) => cosmeticDropTarget(
    maxBytes: cosmeticSourceLimit,
    onDrop: onDrop,
    onError: onError,
  );
}

class _CosmeticDraftWorkbench extends StatefulWidget {
  const _CosmeticDraftWorkbench({required this.client, required this.offer});
  final SupabaseClient client;
  final _GameJson offer;

  @override
  State<_CosmeticDraftWorkbench> createState() =>
      _CosmeticDraftWorkbenchState();
}

class _DraftImageEdit {
  const _DraftImageEdit(
    this.original,
    this.processed,
    this.focus,
    this.cropped, {
    this.binAdjustment = const CatcherBinAdjustment(),
    this.zoom = 1,
  });
  final Uint8List? original;
  final ProcessedCosmeticImage processed;
  final Offset focus;
  final bool cropped;
  final CatcherBinAdjustment binAdjustment;
  final double zoom;
}

class _CosmeticDraftWorkbenchState extends State<_CosmeticDraftWorkbench> {
  static const _cover = 'thumbnail';
  static const _binNames = {
    CosmeticAssetSlot.green: 'Biodegradable',
    CosmeticAssetSlot.blue: 'Recyclable',
    CosmeticAssetSlot.amber: 'Residual',
    CosmeticAssetSlot.red: 'Special waste',
  };
  final _form = GlobalKey<FormState>();
  final _edits = <String, _DraftImageEdit>{};
  final _removed = <String>{};
  late final _previous = CosmeticManifest.fromCatalogRow(widget.offer);
  late final _name = TextEditingController(
    text: widget.offer['name'] as String? ?? '',
  );
  late final _description = TextEditingController(
    text: widget.offer['description'] as String? ?? '',
  );
  late final _price = TextEditingController(
    text: widget.offer['price']?.toString() ?? '',
  );
  late final _level = TextEditingController(
    text: widget.offer['min_level']?.toString() ?? '1',
  );
  late final _accent = TextEditingController(
    text: _previous?.accent ?? '#507659',
  );
  late CosmeticMode _mode =
      _previous?.mode ??
      _initialMode(
        CosmeticCategory.parse(widget.offer['category']) ??
            CosmeticCategory.playerAvatar,
      );
  late CosmeticAssetSlot _single = _previous?.mode == CosmeticMode.binsSingle
      ? _previous!.runtime.keys.single
      : CosmeticAssetSlot.green;
  String? _selected;
  String? _progress;
  String? _error;
  bool _tallArena = true;
  bool _roundPortrait = false;
  bool _showOverlay = true;
  bool _saveFailed = false;
  bool _stale = false;
  bool _visuallyReviewed = false;
  bool get _busy => _progress != null;
  bool get _live => widget.offer['status'] != 'draft';
  late bool _available = widget.offer['available'] == true;
  late bool _retired = widget.offer['status'] == 'retired';
  int get _revision => widget.offer['revision'] as int;
  String get _id => widget.offer['id'] as String;
  bool get _bins =>
      _mode == CosmeticMode.binsFull || _mode == CosmeticMode.binsSingle;

  List<CosmeticAssetSlot> get _slots => switch (_mode) {
    CosmeticMode.binsFull => binSlots,
    CosmeticMode.binsSingle => [_single],
    CosmeticMode.titleText => const [],
    _ => [_mode.imageSlot!],
  };
  List<String> get _fields => [for (final slot in _slots) slot.name, _cover];
  String get _field => _fields.contains(_selected) ? _selected! : _fields.first;
  double? get _sceneryCrop => switch (_mode) {
    CosmeticMode.catcherScenery => .6,
    CosmeticMode.mazeScenery => 7 / 5,
    CosmeticMode.banner => 2,
    _ => null,
  };

  CosmeticMode _initialMode(CosmeticCategory category) => switch (category) {
    CosmeticCategory.mascotOutfit => CosmeticMode.mascotOverlay,
    _ => CosmeticMode.values.firstWhere((mode) => mode.category == category),
  };

  CosmeticAssetReference? _stored(String field) {
    if (_removed.contains(field)) return null;
    if (field == _cover) return _previous?.thumbnail;
    return _previous?.runtime[CosmeticAssetSlot.values.byName(field)];
  }

  bool _ready(String field) =>
      _edits.containsKey(field) || _stored(field) != null;
  late final _saver = CosmeticDraftSaver(
    newPath: (extension) {
      final admin = widget.client.auth.currentUser?.id;
      if (admin == null) {
        throw const FormatException('Sign in as an administrator again.');
      }
      return '$admin/${_adminOperationId()}.$extension';
    },
    upload: _upload,
    commit: (manifest) async =>
        await widget.client
                .rpc(
                  'ecosort_eco_admin_save_asset_manifest',
                  params: {
                    'cosmetic_id': _id,
                    'expected_revision': _revision,
                    'manifest': manifest.toJson(),
                    'draft': {
                      'name': _name.text.trim(),
                      'description': _description.text.trim(),
                      'price': int.tryParse(_price.text.trim()),
                      'min_level': int.parse(_level.text.trim()),
                    },
                  },
                )
                .timeout(const Duration(seconds: 15))
            as int,
  );

  StorageFileApi get _bucket => widget.client.storage.from('eco-shop-art');

  Future<void> _upload(String path, ProcessedCosmeticImage image) async {
    try {
      await _bucket
          .uploadBinary(
            path,
            image.bytes,
            fileOptions: FileOptions(
              contentType: image.mimeType,
              upsert: false,
            ),
          )
          .timeout(const Duration(seconds: 20));
    } on StorageException catch (error) {
      if (error.statusCode != '409' && error.error != 'Duplicate') rethrow;
      final saved = await _download(path);
      if (sha256.convert(saved).toString() != image.hash) {
        throw const FormatException(
          'An uploaded file differs from this draft. Close and reopen the editor.',
        );
      }
    }
  }

  Future<Uint8List> _download(String path) async {
    final response = await http
        .get(Uri.parse(_bucket.getPublicUrl(path)))
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200 ||
        response.bodyBytes.length > cosmeticOutputLimit) {
      throw const FormatException(
        'The saved asset could not be read. Try again or replace it.',
      );
    }
    return response.bodyBytes;
  }

  @override
  void dispose() {
    for (final controller in [_name, _description, _price, _level, _accent]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _choose() async {
    final field = _field;
    setState(() {
      _progress = 'Waiting for image selection…';
      _error = null;
    });
    try {
      final data = await pickWasteImage(maxBytes: cosmeticSourceLimit);
      if (!mounted || data == null) return;
      final bytes = base64Decode(data.substring(data.indexOf(',') + 1));
      await _prepare(field, bytes);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) {
        setState(() => _error = 'The file could not be read. Choose it again.');
      }
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<void> _prepare(
    String field,
    Uint8List bytes, {
    Offset focus = const Offset(.5, .5),
    bool crop = false,
    double zoom = 1,
    CatcherBinAdjustment binAdjustment = const CatcherBinAdjustment(),
  }) async {
    final retained = _edits.entries
        .where((entry) => entry.key != field)
        .fold<int>(
          0,
          (total, entry) => total + (entry.value.original?.length ?? 0),
        );
    if (retained + bytes.length > cosmeticDraftInputLimit) {
      setState(
        () => _error = 'This draft can hold 16 MiB of originals. Remove an unused file or choose a smaller image.',
      );
      return;
    }
    setState(() {
      _progress = 'Decoding and processing artwork…';
      _error = null;
    });
    try {
      final result = await processCosmeticImage(
        bytes,
        _mode,
        thumbnail: field == _cover,
        trustedPng: true,
        cropRatio: crop ? _sceneryCrop : null,
        focus: focus,
        zoom: zoom,
        binAdjustment: binAdjustment,
      );
      if (mounted) {
        setState(() {
          _edits[field] = _DraftImageEdit(
            bytes,
            result,
            focus,
            crop,
            binAdjustment: binAdjustment,
            zoom: zoom,
          );
          if (_bins && field != _cover) _invalidateCover();
          if (!_bins && field != _cover && _edits[_cover]?.original == null) {
            _invalidateCover();
          }
        });
      }
      if (mounted && !_bins && field != _cover && !_ready(_cover)) {
        final cover = await _runtimeCover();
        if (mounted) {
          setState(
            () => _edits[_cover] = _DraftImageEdit(
              null,
              cover,
              const Offset(.5, .5),
              false,
            ),
          );
        }
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) {
        setState(
          () => _error =
              'Processing failed. Your previous artwork is still selected.',
        );
      }
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  void _invalidateCover() {
    _edits.remove(_cover);
    _removed.add(_cover);
  }

  bool get _savedDraftMatches {
    final saved = _previous;
    return saved != null &&
        _edits.isEmpty &&
        _removed.isEmpty &&
        _mode == saved.mode &&
        (_mode != CosmeticMode.binsSingle ||
            saved.runtime.containsKey(_single)) &&
        (_mode != CosmeticMode.mazeScenery ||
            _accent.text.trim() == saved.accent) &&
        _name.text.trim() == widget.offer['name'] &&
        _description.text.trim() == (widget.offer['description'] ?? '') &&
        int.tryParse(_price.text.trim()) == widget.offer['price'] &&
        int.tryParse(_level.text.trim()) == widget.offer['min_level'];
  }

  Future<void> _publish() async {
    if (_busy || !_savedDraftMatches || !_visuallyReviewed) return;
    final args = {'cosmetic_id': _id, 'expected_revision': _revision};
    setState(() {
      _progress = 'Validating stored artwork…';
      _error = null;
    });
    try {
      await widget.client.functions
          .invoke('validate-cosmetic', body: args)
          .timeout(const Duration(seconds: 35));
      await widget.client
          .rpc('ecosort_eco_admin_publish_manifest', params: args)
          .timeout(const Duration(seconds: 15));
      if (mounted) Navigator.pop(context, true);
    } on FunctionException catch (error) {
      final details = error.details;
      if (mounted) {
        setState(() {
          _error = details is Map && details['message'] is String
              ? details['message'] as String
              : 'Trusted artwork validation is unavailable. Retry when the validator is deployed.';
        });
      }
    } on PostgrestException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) {
        setState(
          () => _error = 'Publishing could not be confirmed. Reopen the catalog to check the item status.',
        );
      }
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<void> _loadSavedArtwork(String field) async {
    final saved = _stored(field);
    if (saved == null) return;
    setState(() {
      _progress = 'Loading the saved artwork…';
      _error = null;
    });
    try {
      final bytes = await _download(saved.path);
      if (mounted) await _prepare(field, bytes);
    } on Object {
      if (mounted) {
        setState(
          () => _error = 'The saved artwork could not be loaded. Retry, or replace the image.',
        );
      }
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<ProcessedCosmeticImage> _binThumbnail() async {
    final resolved = <Uint8List>[];
    for (final slot in binSlots) {
      if (!_slots.contains(slot)) {
        final art = await rootBundle.load(_classicBin(slot));
        resolved.add(
          art.buffer.asUint8List(art.offsetInBytes, art.lengthInBytes),
        );
      } else if (_edits[slot.name] case final edit?) {
        resolved.add(edit.processed.bytes);
      } else {
        final saved = _stored(slot.name);
        if (saved == null) {
          throw const FormatException('Complete all required bin slots.');
        }
        resolved.add(await _download(saved.path));
      }
    }
    return composeCosmeticThumbnail(resolved, grid: true, binCollection: true);
  }

  Future<void> _generateCover() async {
    setState(() {
      _progress = 'Composing the Shop thumbnail…';
      _error = null;
    });
    try {
      final cover = await _runtimeCover();
      if (mounted) {
        setState(() {
          _edits[_cover] = _DraftImageEdit(
            null,
            cover,
            const Offset(.5, .5),
            false,
          );
          _selected = _cover;
        });
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) {
        setState(
          () => _error = 'The thumbnail could not be generated. Try again or choose a cover.',
        );
      }
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<ProcessedCosmeticImage> _runtimeCover() async {
    if (_bins) return _binThumbnail();
    final slot = _slots.single.name;
    final bytes =
        _edits[slot]?.processed.bytes ?? await _download(_stored(slot)!.path);
    final layers = <Uint8List>[];
    if (_mode == CosmeticMode.mascotOverlay) {
      final shelly = await rootBundle.load('assets/expedition/shelly.png');
      layers.add(
        shelly.buffer.asUint8List(shelly.offsetInBytes, shelly.lengthInBytes),
      );
    }
    return composeCosmeticThumbnail([...layers, bytes], trustedPng: true);
  }

  Future<void> _save() async {
    if (_busy || _stale || !_form.currentState!.validate()) return;
    if (_live) {
      setState(() {
        _progress = 'Saving offer…';
        _error = null;
      });
      try {
        await widget.client
            .rpc(
              'ecosort_eco_admin_manage_manifest',
              params: {
                'cosmetic_id': _id,
                'expected_revision': _revision,
                'offer': {
                  'name': _name.text.trim(),
                  'description': _description.text.trim(),
                  'price': int.tryParse(_price.text.trim()),
                  'min_level': int.parse(_level.text.trim()),
                  'available': _available && !_retired,
                  'status': _retired ? 'retired' : 'published',
                },
              },
            )
            .timeout(const Duration(seconds: 15));
        if (mounted) Navigator.pop(context, true);
      } on PostgrestException catch (error) {
        if (mounted) setState(() => _error = error.message);
      } on Object {
        if (mounted) {
          setState(
            () => _error =
                'Could not save the offer. Retry or reopen the catalog.',
          );
        }
      } finally {
        if (mounted) setState(() => _progress = null);
      }
      return;
    }
    if (!_slots.every((slot) => _ready(slot.name))) {
      setState(
        () => _error =
            'Add artwork for every required runtime slot before saving.',
      );
      return;
    }
    if (!widget.offer.containsKey('asset_manifest')) {
      setState(
        () => _error = 'Saving requires Shop migrations 02000 then 02100. Your files are still local.',
      );
      return;
    }
    setState(() {
      _progress = 'Preparing draft…';
      _error = null;
      _saveFailed = false;
    });
    try {
      final cover = _bins
          ? await _binThumbnail()
          : _edits[_cover]?.processed ??
                (_slots.isNotEmpty && _stored(_cover) == null
                    ? await _runtimeCover()
                    : null);
      final storedCover = _bins ? _previous?.thumbnail : _stored(_cover);
      final unchangedCover = cover != null && cover.hash == storedCover?.sha256;
      await _saver.save(
        cosmeticId: _id,
        mode: _mode,
        files: {
          for (final slot in _slots)
            if (_edits[slot.name] case final edit?) slot: edit.processed,
        },
        savedSlots: {for (final slot in _slots) slot: ?_stored(slot.name)},
        cover: unchangedCover ? null : cover,
        savedCover: storedCover,
        previous: _previous,
        accent: _mode == CosmeticMode.mazeScenery ? _accent.text.trim() : null,
        onProgress: (done, total) {
          if (mounted) {
            setState(() {
              _progress = done == total
                  ? 'Saving the draft manifest…'
                  : 'Uploaded $done of $total files…';
            });
          }
        },
      );
      if (mounted) Navigator.pop(context, true);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _stale = error is PostgrestException && error.code == '40001';
          _saveFailed = true;
          _error = switch (error) {
            FormatException(:final message) => message,
            PostgrestException(code: 'PGRST202') =>
              'Versioned draft saving requires Shop migration 02100.',
            PostgrestException(code: '40001') => 'This draft changed on the server. Close and reopen it before applying your edits.',
            PostgrestException(code: '22023', :final message) => message,
            _ =>
              'The draft could not be saved. Retry to reuse completed uploads.',
          };
        });
      }
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  String _slotLabel(String field) => field == _cover
      ? 'Shop thumbnail (optional)'
      : _binNames[CosmeticAssetSlot.values.byName(field)] ??
            switch (field) {
              'scenery' => 'Runtime scenery',
              'sprite' => 'Full mascot sprite',
              'overlay' => 'Shelly outfit layer',
              'portrait' => 'Runtime portrait',
              'frame' => 'Transparent avatar frame',
              _ => 'Runtime profile banner',
            };

  String _rules(String field) {
    if (_bins && field == _cover) {
      return 'The Shop thumbnail combines all four resolved bin sprites in category order.';
    }
    if (field == _cover) {
      return 'A separate preview for the Shop. It does not change equipped artwork.';
    }
    return switch (_mode) {
      CosmeticMode.binsFull || CosmeticMode.binsSingle => 'Use transparent bin artwork, one file per selected category. Keep the mouth and existing padding visible.',
      CosmeticMode.mascotOverlay => 'Keep the 980 × 1220 Shelly canvas. Use a transparent layer and leave her face clear.',
      CosmeticMode.mascotSprite => 'Use a complete transparent mascot sprite. Its aspect ratio is preserved.',
      CosmeticMode.portrait => 'Square output is required. Use the focal controls to position the crop.',
      CosmeticMode.frame => 'Use a transparent frame with a clear center. Extra space is padded, with no stretching.',
      _ => 'The source ratio is preserved by default. Enable a placement crop only if it suits this image.',
    };
  }

  String _imageInfo(CosmeticDimensions? dimensions, int? bytes, String? mime) =>
      [
        if (dimensions != null) '${dimensions.width} × ${dimensions.height}',
        if (bytes != null) '${(bytes / 1024).toStringAsFixed(1)} KiB',
        if (mime != null) mime.split('/').last.toUpperCase(),
      ].join(' · ');

  Widget _art(
    String field, {
    BoxFit fit = BoxFit.contain,
    Alignment alignment = Alignment.center,
    String? fallback,
  }) {
    Widget missing() => fallback != null
        ? Image.asset(fallback, fit: fit, alignment: alignment)
        : const Center(
            child: Icon(Icons.image_outlined, color: Colors.white60),
          );
    if (_edits[field] case final edit?) {
      return Image.memory(edit.processed.bytes, fit: fit, alignment: alignment);
    }
    final saved = _stored(field);
    return saved == null
        ? missing()
        : Image.network(
            _bucket.getPublicUrl(saved.path),
            fit: fit,
            alignment: alignment,
            errorBuilder: (_, _, _) => missing(),
          );
  }

  Widget _comparison(String field) {
    final pending = _edits[field];
    final original = pending?.original;
    final originalInfo = pending?.processed.source;
    final visible = pending?.processed.visibleBounds;
    final saved = _stored(field);
    Widget panel(String label, Widget image, String detail) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          SizedBox(
            height: 110,
            width: double.infinity,
            child: ColoredBox(color: const Color(0xFF173F38), child: image),
          ),
          const SizedBox(height: 4),
          Text(detail, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        panel(
          'Original',
          original != null
              ? Image.memory(original, fit: BoxFit.contain, cacheWidth: 330)
              : const Center(
                  child: Icon(Icons.image_outlined, color: Colors.white60),
                ),
          originalInfo == null || original == null
              ? 'Original files stay local'
              : _imageInfo(
                  originalInfo.size,
                  originalInfo.byteSize,
                  originalInfo.mimeType,
                ),
        ),
        panel(
          'Processed',
          !_bins
              ? _art(field)
              : Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _art(field),
                        CustomPaint(
                          painter: _BinCanvasGuides(
                            pending?.binAdjustment.padding ??
                                const CatcherBinAdjustment().padding,
                            pending?.processed.placementBounds,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          pending == null
              ? saved == null
                    ? 'Choose a source file'
                    : _imageInfo(
                        saved.processed,
                        saved.byteSize,
                        saved.mimeType,
                      )
              : '${_imageInfo(pending.processed.size, pending.processed.bytes.length, pending.processed.mimeType)}\n'
                    '${pending.processed.transparency ? 'Transparency detected' : 'No transparency in sample'} · Local checks passed'
                    '${visible == null ? '' : '\nVisible source: ${visible.width.toInt()} × ${visible.height.toInt()}'}',
        ),
      ],
    );
  }

  Widget _binSlotOverview() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final slot in binSlots)
        SizedBox(
          width: 128,
          child: _PlayerPanelSurface(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 44,
                    width: double.infinity,
                    child: _slots.contains(slot)
                        ? _art(slot.name)
                        : Image.asset(_classicBin(slot)),
                  ),
                  Text(
                    _binNames[slot]!,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    !_slots.contains(slot)
                        ? 'Inherited · Classic'
                        : _ready(slot.name)
                        ? 'Custom · Ready'
                        : 'Custom · Required',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );

  Widget _focalControls(
    String field,
    _DraftImageEdit edit,
    Uint8List original,
  ) {
    final placement =
        _mode == CosmeticMode.mascotSprite || _mode == CosmeticMode.frame;
    final shouldCrop = _mode != CosmeticMode.portrait && !placement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (shouldCrop)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Crop to the placement ratio'),
            subtitle: Text(
              'This trims the source to ${_sceneryCrop!.toStringAsFixed(2)}:1. Review the result below.',
            ),
            value: edit.cropped,
            onChanged: _busy
                ? null
                : (active) => _prepare(
                    field,
                    original,
                    focus: edit.focus,
                    crop: active == true,
                  ),
          ),
        if (!shouldCrop || edit.cropped)
          _DraftFocalSliders(
            key: ValueKey((_mode, field, 'focal-adjustment')),
            focus: edit.focus,
            zoom: edit.zoom,
            placement: placement,
            enabled: !_busy,
            onChanged: (focus, zoom) => _prepare(
              field,
              original,
              focus: focus,
              crop: edit.cropped,
              zoom: zoom,
            ),
          ),
        TextButton(
          onPressed: _busy ? null : () => _prepare(field, original),
          child: const Text('Reset to Auto Fit'),
        ),
      ],
    );
  }

  String _classicBin(CosmeticAssetSlot slot) =>
      'assets/expedition/games/bins/bin_${slot.name}.png';
  static const _shelly = 'assets/expedition/shelly.png';
  static const _sampleAvatar =
      'assets/expedition/players/avatars/avatar-diver.jpg';

  Widget _placement() {
    final artwork = switch (_mode) {
      CosmeticMode.binsFull ||
      CosmeticMode.binsSingle ||
      CosmeticMode.catcherScenery => _DraftCatcherPreview(
        tall: _tallArena,
        customScenery:
            _mode == CosmeticMode.catcherScenery && _ready('scenery'),
        scenery: _art(
          'scenery',
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          fallback: 'assets/expedition/games/catcher-arena-reference.webp',
        ),
        bins: [
          for (final slot in binSlots)
            if (_bins && _slots.contains(slot))
              _art(
                slot.name,
                alignment: Alignment.bottomCenter,
                fallback: _classicBin(slot),
              )
            else
              Image.asset(_classicBin(slot), alignment: Alignment.bottomCenter),
        ],
      ),
      CosmeticMode.mazeScenery => Stack(
        fit: StackFit.expand,
        children: [
          _art(
            'scenery',
            fit: BoxFit.cover,
            fallback: 'assets/expedition/games/maze.jpg',
          ),
          const ColoredBox(color: Color(0x99071D17)),
          Center(
            child: AspectRatio(
              aspectRatio: 7 / 5,
              child: CustomPaint(
                painter: _DraftMazePainter(
                  Color(
                    0xff000000 |
                        (int.tryParse(
                              _accent.text.replaceFirst('#', ''),
                              radix: 16,
                            ) ??
                            0x507659),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      CosmeticMode.mascotSprite || CosmeticMode.mascotOverlay => Center(
        child: AspectRatio(
          aspectRatio: 980 / 1220,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_mode == CosmeticMode.mascotOverlay) Image.asset(_shelly),
              if (_ready(_mode.imageSlot!.name) &&
                  (_mode != CosmeticMode.mascotOverlay || _showOverlay))
                _art(_mode.imageSlot!.name),
            ],
          ),
        ),
      ),
      _ => Stack(
        fit: StackFit.expand,
        children: [
          if (_mode == CosmeticMode.banner) _art('banner', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x25081310), Color(0xCC081310)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox.square(
                      dimension: 72,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          _roundPortrait ? 36 : 18,
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _art(
                              'portrait',
                              fit: BoxFit.cover,
                              fallback: _sampleAvatar,
                            ),
                            if (_mode == CosmeticMode.frame && _ready('frame'))
                              _art('frame', fit: BoxFit.contain),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sample explorer',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_mode == CosmeticMode.titleText)
                            Text(
                              _name.text.isEmpty ? 'Title preview' : _name.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFBDE979),
                                fontSize: 12,
                              ),
                            ),
                          const Text(
                            'Player Record',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const LinearProgressIndicator(
                  value: .55,
                  color: Color(0xFF8ED179),
                ),
              ],
            ),
          ),
        ],
      ),
    };
    return _PlayerPanelSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.all(10),
            child: Text('Placement preview · Representative Android layout'),
          ),
          if (_mode == CosmeticMode.portrait || _mode == CosmeticMode.frame)
            SwitchListTile(
              title: const Text('Circular portrait preview'),
              value: _roundPortrait,
              onChanged: (value) => setState(() => _roundPortrait = value),
            ),
          if (_mode == CosmeticMode.mascotOverlay)
            SwitchListTile(
              title: const Text('Show outfit layer on Shelly'),
              value: _showOverlay,
              onChanged: (value) => setState(() => _showOverlay = value),
            ),
          if (_bins || _mode == CosmeticMode.catcherScenery)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Tall phone')),
                    ButtonSegment(value: false, label: Text('Compact phone')),
                  ],
                  selected: {_tallArena},
                  onSelectionChanged: (value) =>
                      setState(() => _tallArena = value.single),
                ),
              ),
            ),
          SizedBox(
            height: _bins || _mode == CosmeticMode.catcherScenery ? 260 : 165,
            child: ColoredBox(color: const Color(0xFF103C34), child: artwork),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mode = _mode;
    final field = _field;
    final edit = _edits[field];
    final scenery = _edits['scenery']?.processed.scenery;
    bool isCurrentDropTarget() =>
        mounted && !_busy && _mode == mode && _field == field;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          _revision == 0 ? 'Create custom item' : 'Edit cosmetic draft',
        ),
        content: SizedBox(
          width: 610,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  _live
                      ? 'Published artwork stays tied to this revision.'
                      : 'Versioned drafts stay unavailable to players.',
                ),
                DropdownButtonFormField<CosmeticCategory>(
                  key: const ValueKey('cosmetic-draft-type'),
                  initialValue: _mode.category,
                  decoration: const InputDecoration(labelText: 'Cosmetic type'),
                  items: [
                    for (final type in CosmeticCategory.values)
                      DropdownMenuItem(
                        value: type,
                        child: Text(_shopCategories[type.name]!),
                      ),
                  ],
                  onChanged: _busy || _revision != 0
                      ? null
                      : (category) => setState(() {
                          _mode = _initialMode(category!);
                          _selected = null;
                          _edits.clear();
                          _removed.clear();
                          _error = null;
                        }),
                ),
                TextFormField(
                  controller: _name,
                  enabled:
                      !_busy && (!_live || _mode != CosmeticMode.titleText),
                  decoration: const InputDecoration(labelText: 'Display name'),
                  onChanged: (_) => setState(() {}),
                  validator: (value) =>
                      value == null ||
                          value.trim().isEmpty ||
                          value.trim().length >
                              (_mode == CosmeticMode.titleText ? 36 : 120) ||
                          (_mode == CosmeticMode.titleText &&
                              RegExp(r'[\u0000-\u001f\u007f]').hasMatch(value))
                      ? (_mode == CosmeticMode.titleText
                            ? 'Enter a single-line title up to 36 characters.'
                            : 'Enter a name up to 120 characters.')
                      : null,
                ),
                TextFormField(
                  controller: _description,
                  enabled: !_busy,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Shop description',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) => (value?.length ?? 0) > 1500
                      ? 'Use up to 1,500 characters.'
                      : null,
                ),
                TextFormField(
                  controller: _price,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'EcoCoins price',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final amount = int.tryParse(value.trim());
                    return amount == null || amount < 1 || amount > 100000
                        ? 'Enter 1–100,000 EcoCoins.'
                        : null;
                  },
                ),
                TextFormField(
                  controller: _level,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Minimum campaign player level',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final level = int.tryParse(value?.trim() ?? '');
                    return level == null || level < 1 || level > 100
                        ? 'Enter a level from 1 to 100.'
                        : null;
                  },
                ),
                if (_live) ...[
                  SwitchListTile(
                    title: const Text('Available in Eco Shop'),
                    value: _available && !_retired,
                    onChanged: _busy || _retired
                        ? null
                        : (value) => setState(() => _available = value),
                  ),
                  SwitchListTile(
                    title: const Text('Retired'),
                    value: _retired,
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _retired = value),
                  ),
                ],
                if (!_live &&
                    (_bins || _mode.category == CosmeticCategory.mascotOutfit))
                  SegmentedButton<CosmeticMode>(
                    segments: _bins
                        ? const [
                            ButtonSegment(
                              value: CosmeticMode.binsFull,
                              label: Text('Full bin set'),
                            ),
                            ButtonSegment(
                              value: CosmeticMode.binsSingle,
                              label: Text('Single bin skin'),
                            ),
                          ]
                        : const [
                            ButtonSegment(
                              value: CosmeticMode.mascotOverlay,
                              label: Text('Shelly outfit layer'),
                            ),
                            ButtonSegment(
                              value: CosmeticMode.mascotSprite,
                              label: Text('Full mascot sprite'),
                            ),
                          ],
                    selected: {_mode},
                    onSelectionChanged: _busy
                        ? null
                        : (selection) => setState(() {
                            _mode = selection.single;
                            if (_bins) _invalidateCover();
                            _selected = null;
                            _error = null;
                          }),
                  ),
                if (!_live && _mode == CosmeticMode.binsSingle)
                  DropdownButtonFormField<CosmeticAssetSlot>(
                    initialValue: _single,
                    decoration: const InputDecoration(
                      labelText: 'Waste category',
                    ),
                    items: [
                      for (final slot in binSlots)
                        DropdownMenuItem(
                          value: slot,
                          child: Text(_binNames[slot]!),
                        ),
                    ],
                    onChanged: _busy
                        ? null
                        : (slot) => setState(() {
                            _single = slot!;
                            _invalidateCover();
                            _selected = null;
                          }),
                  ),
                if (_mode == CosmeticMode.mazeScenery)
                  TextFormField(
                    controller: _accent,
                    enabled: !_busy && !_live,
                    decoration: const InputDecoration(
                      labelText: 'Hedge accent',
                      helperText: 'For example, #507659',
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (value) =>
                        RegExp(r'^#[0-9a-fA-F]{6}$')
                            .hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Use a six-digit hex color.',
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final slot in _fields)
                      ChoiceChip(
                        label: Text(_slotLabel(slot)),
                        selected: field == slot,
                        avatar: Icon(
                          _ready(slot)
                              ? Icons.check_circle_outline
                              : Icons.image_outlined,
                          size: 16,
                        ),
                        onSelected: _busy
                            ? null
                            : (_) => setState(() {
                                _selected = slot;
                                _error = null;
                              }),
                      ),
                  ],
                ),
                Text(_rules(field)),
                if (_bins) ...[
                  _binSlotOverview(),
                  const Text(
                    'Check that each sprite represents its waste category and that its visible mouth aligns with the drop target. The category label and hitbox stay fixed.',
                  ),
                  const Text(
                    'The Shop thumbnail is generated from all four resolved bins when you save.',
                  ),
                ],
                if (_mode == CosmeticMode.mascotOverlay && field != _cover)
                  TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri.base.resolve('assets/assets/expedition/shelly.png'),
                    ),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Open Shelly alignment template'),
                  ),
                Text(
                  _slots.isEmpty
                      ? 'The title uses text at runtime. Artwork is optional.'
                      : '${_slots.where((slot) => _ready(slot.name)).length} of ${_slots.length} required runtime slots ready.',
                ),
                if (!_live)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!_bins || field != _cover)
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _choose,
                          icon: const Icon(Icons.upload_outlined),
                          label: Text(
                            _ready(field) ? 'Replace image' : 'Choose image',
                          ),
                        ),
                      if (field == _cover && _slots.isNotEmpty)
                        OutlinedButton(
                          onPressed:
                              _busy ||
                                  !_slots.every((slot) => _ready(slot.name))
                              ? null
                              : _generateCover,
                          child: const Text('Generate thumbnail'),
                        ),
                      if (_ready(field) && (!_bins || field != _cover))
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _edits.remove(field);
                                  _removed.add(field);
                                  if (field != _cover &&
                                      (_bins ||
                                          _edits[_cover]?.original == null)) {
                                    _invalidateCover();
                                  }
                                  _error = null;
                                }),
                          child: const Text('Remove image'),
                        ),
                      if ((!_bins || field != _cover) &&
                          (_removed.contains(field) || edit != null))
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _edits.remove(field);
                                  _removed.remove(field);
                                  if (field != _cover &&
                                      (_bins ||
                                          _edits[_cover]?.original == null)) {
                                    _invalidateCover();
                                  }
                                  _error = null;
                                }),
                          child: const Text('Reset slot'),
                        ),
                    ],
                  ),
                if (!_live && !_busy && (!_bins || field != _cover))
                  CosmeticArtworkDropTarget(
                    key: ValueKey((mode, field, 'drop-target')),
                    onDrop: (bytes) async {
                      if (isCurrentDropTarget()) {
                        await _prepare(field, bytes);
                      }
                    },
                    onError: (message) {
                      if (isCurrentDropTarget()) {
                        setState(() => _error = message);
                      }
                    },
                  ),
                _comparison(field),
                if (!_live &&
                    field != _cover &&
                    edit == null &&
                    _stored(field) != null)
                  TextButton.icon(
                    onPressed: _busy ? null : () => _loadSavedArtwork(field),
                    icon: const Icon(Icons.tune),
                    label: const Text('Reprocess saved artwork'),
                  ),
                if (_bins && edit?.original != null)
                  _BinAdjustmentControls(
                    key: ValueKey((mode.category, field, 'bin-adjustment')),
                    source: edit!.original!,
                    current: edit.binAdjustment,
                    enabled: !_busy,
                    onApply: (value) =>
                        _prepare(field, edit.original!, binAdjustment: value),
                  ),
                if (field != _cover &&
                    edit != null &&
                    edit.original != null &&
                    (_mode == CosmeticMode.portrait ||
                        _mode == CosmeticMode.mascotSprite ||
                        _mode == CosmeticMode.frame ||
                        _sceneryCrop != null))
                  _focalControls(field, edit, edit.original!),
                if (!_live &&
                    mode == CosmeticMode.mazeScenery &&
                    scenery != null)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _accent.text = scenery.accent),
                    child: Text('Use suggested accent ${scenery.accent}'),
                  ),
                _placement(),
                if ((mode == CosmeticMode.catcherScenery ||
                        mode == CosmeticMode.banner) &&
                    edit?.processed.scenery?.busy == true)
                  const Text(
                    'Bright or strongly contrasting areas detected. Check that game objects and text are readable in the preview.',
                  ),
                if (!_live && _previous != null)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'I reviewed the saved artwork or title in its mobile placement.',
                    ),
                    subtitle: Text(
                      !_savedDraftMatches
                          ? 'Save your changes and reopen this draft to publish.'
                          : widget.offer['price'] == null
                          ? 'Set an EcoCoins price and save before publishing.'
                          : 'Publishing runs a server check on the exact saved files.',
                    ),
                    value: _savedDraftMatches && _visuallyReviewed,
                    onChanged:
                        _busy ||
                            !_savedDraftMatches ||
                            widget.offer['price'] == null
                        ? null
                        : (value) => setState(
                            () => _visuallyReviewed = value ?? false,
                          ),
                  ),
                if (_progress case final progress?) ...[
                  const LinearProgressIndicator(),
                  Semantics(liveRegion: true, child: Text(progress)),
                ],
                if (_error case final error?)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _busy || _stale ? null : _save,
            child: Text(
              _live
                  ? 'Save offer'
                  : _saveFailed && !_stale
                  ? 'Retry save'
                  : 'Save draft',
            ),
          ),
          if (!_live && _previous != null)
            FilledButton(
              onPressed:
                  !_busy &&
                      _savedDraftMatches &&
                      _visuallyReviewed &&
                      widget.offer['price'] != null
                  ? _publish
                  : null,
              child: const Text('Validate and publish'),
            ),
        ],
      ),
    );
  }
}

class _DraftFocalSliders extends StatefulWidget {
  const _DraftFocalSliders({
    super.key,
    required this.focus,
    required this.zoom,
    required this.placement,
    required this.enabled,
    required this.onChanged,
  });
  final Offset focus;
  final double zoom;
  final bool placement;
  final bool enabled;
  final void Function(Offset, double) onChanged;

  @override
  State<_DraftFocalSliders> createState() => _DraftFocalSlidersState();
}

class _DraftFocalSlidersState extends State<_DraftFocalSliders> {
  late Offset _focus = widget.focus;
  late double _zoom = widget.zoom;

  @override
  void didUpdateWidget(_DraftFocalSliders oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focus != oldWidget.focus) _focus = widget.focus;
    if (widget.zoom != oldWidget.zoom) _zoom = widget.zoom;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Zoom'),
      Slider(
        min: widget.placement ? .7 : 1,
        max: widget.placement ? 1 : 2.5,
        value: _zoom,
        onChanged: widget.enabled
            ? (value) => setState(() => _zoom = value)
            : null,
        onChangeEnd: (_) => widget.onChanged(_focus, _zoom),
      ),
      const Text('Horizontal focal position'),
      Slider(
        value: _focus.dx,
        onChanged: widget.enabled
            ? (value) => setState(() => _focus = Offset(value, _focus.dy))
            : null,
        onChangeEnd: (_) => widget.onChanged(_focus, _zoom),
      ),
      const Text('Vertical focal position'),
      Slider(
        value: _focus.dy,
        onChanged: widget.enabled
            ? (value) => setState(() => _focus = Offset(_focus.dx, value))
            : null,
        onChangeEnd: (_) => widget.onChanged(_focus, _zoom),
      ),
    ],
  );
}

class _BinAdjustmentControls extends StatefulWidget {
  const _BinAdjustmentControls({
    super.key,
    required this.source,
    required this.current,
    required this.enabled,
    required this.onApply,
  });
  final Uint8List source;
  final CatcherBinAdjustment current;
  final bool enabled;
  final ValueChanged<CatcherBinAdjustment> onApply;

  @override
  State<_BinAdjustmentControls> createState() => _BinAdjustmentControlsState();
}

class _BinAdjustmentControlsState extends State<_BinAdjustmentControls> {
  late CatcherBinAdjustment _value = widget.current;

  @override
  void didUpdateWidget(covariant _BinAdjustmentControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.current != oldWidget.current ||
        widget.source != oldWidget.source) {
      _value = widget.current;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget slider(
      String label,
      double value,
      double min,
      double max,
      void Function(double) update,
    ) => Row(
      children: [
        SizedBox(width: 117, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: 60,
            semanticFormatterCallback: (value) =>
                '$label ${(value * 100).round()}%',
            onChanged: widget.enabled ? update : null,
          ),
        ),
        SizedBox(width: 42, child: Text('${(value * 100).round()}%')),
      ],
    );
    return _PlayerPanelSurface(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bin canvas adjustment',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            slider(
              'Zoom',
              _value.zoom,
              .6,
              1.3,
              (value) => setState(
                () => _value = CatcherBinAdjustment(
                  zoom: value,
                  horizontal: _value.horizontal,
                  vertical: _value.vertical,
                  padding: _value.padding,
                ),
              ),
            ),
            slider(
              'Horizontal',
              _value.horizontal,
              -1,
              1,
              (value) => setState(
                () => _value = CatcherBinAdjustment(
                  zoom: _value.zoom,
                  horizontal: value,
                  vertical: _value.vertical,
                  padding: _value.padding,
                ),
              ),
            ),
            slider(
              'Vertical',
              _value.vertical,
              -1,
              1,
              (value) => setState(
                () => _value = CatcherBinAdjustment(
                  zoom: _value.zoom,
                  horizontal: _value.horizontal,
                  vertical: value,
                  padding: _value.padding,
                ),
              ),
            ),
            slider(
              'Safe padding',
              _value.padding,
              .02,
              .14,
              (value) => setState(
                () => _value = CatcherBinAdjustment(
                  zoom: _value.zoom,
                  horizontal: _value.horizontal,
                  vertical: _value.vertical,
                  padding: value,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton(
                  onPressed: widget.enabled
                      ? () => widget.onApply(
                          CatcherBinAdjustment(padding: _value.padding),
                        )
                      : null,
                  child: const Text('Auto Fit'),
                ),
                TextButton(
                  onPressed: widget.enabled
                      ? () => widget.onApply(const CatcherBinAdjustment())
                      : null,
                  child: const Text('Reset adjustment'),
                ),
                FilledButton(
                  onPressed: widget.enabled
                      ? () => widget.onApply(_value)
                      : null,
                  child: const Text('Apply adjustment'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BinCanvasGuides extends CustomPainter {
  const _BinCanvasGuides(this.padding, this.placement);
  final double padding;
  final Rect? placement;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white60
      ..style = PaintingStyle.stroke;
    canvas.drawRect((Offset.zero & size).deflate(size.width * padding), paint);
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      paint,
    );
    if (placement case final bounds?) {
      final scale = size.width / CatcherBinPlacement.classicCanvas;
      canvas.drawRect(
        Rect.fromLTRB(
          bounds.left * scale,
          bounds.top * scale,
          bounds.right * scale,
          bounds.bottom * scale,
        ),
        paint..color = const Color(0xff97df8d),
      );
    }
  }

  @override
  bool shouldRepaint(_BinCanvasGuides oldDelegate) =>
      padding != oldDelegate.padding || placement != oldDelegate.placement;
}

class _DraftCatcherPreview extends StatelessWidget {
  const _DraftCatcherPreview({
    required this.scenery,
    required this.bins,
    required this.tall,
    required this.customScenery,
  });
  final Widget scenery;
  final List<Widget> bins;
  final bool tall;
  final bool customScenery;
  static const _labels = [
    'Biodegradable',
    'Recyclable',
    'Residual',
    'Special Waste',
  ];
  static const _tints = [
    Color(0xFFBAE795),
    Color(0xFFA2DFFD),
    Color(0xFFFFCB79),
    Color(0xFFF8ADA3),
  ];

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: tall ? 360 / 780 : 360 / 568,
      child: Column(
        children: [
          const Text(
            'SCORE     TIME     LIVES',
            style: TextStyle(color: Colors.white, fontSize: 11),
          ),
          const SizedBox(height: 5),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                CatcherBinPlacement.arenaRadius,
              ),
              child: LayoutBuilder(
                builder: (context, bounds) => Stack(
                  fit: StackFit.expand,
                  children: [
                    scenery,
                    if (customScenery)
                      const ColoredBox(color: Color(0x4d061d26)),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, .35, .70, 1],
                          colors: [
                            Color(0x14041A22),
                            Color(0x2D041A22),
                            Color(0x41041A22),
                            Color(0xF202151C),
                          ],
                        ),
                      ),
                    ),
                    const CustomPaint(painter: _DraftCatcherLanes()),
                    Align(
                      alignment: const Alignment(0, -.3),
                      child: Image.asset(
                        'assets/expedition/games/waste/paper-bag.webp',
                        height: 27,
                      ),
                    ),
                    for (var i = 0; i < 4; i++) ...[
                      Positioned(
                        left:
                            bounds.maxWidth *
                            (CatcherBinPlacement.openingLeft(i) -
                                CatcherBinPlacement.artworkSideBleed),
                        width:
                            bounds.maxWidth *
                            (CatcherBinPlacement.openingWidth +
                                2 * CatcherBinPlacement.artworkSideBleed),
                        top:
                            bounds.maxHeight *
                            (CatcherBinPlacement.openingTop -
                                CatcherBinPlacement.artworkTopBleed),
                        bottom:
                            bounds.maxHeight *
                            (CatcherBinPlacement.containerBottom +
                                CatcherBinPlacement.artworkBottomInset),
                        child: bins[i],
                      ),
                      Positioned(
                        left:
                            bounds.maxWidth *
                            CatcherBinPlacement.openingLeft(i),
                        width:
                            bounds.maxWidth * CatcherBinPlacement.openingWidth,
                        top: bounds.maxHeight * CatcherBinPlacement.openingTop,
                        height:
                            bounds.maxHeight *
                            CatcherBinPlacement.openingHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white38),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                      Positioned(
                        left:
                            bounds.maxWidth *
                            CatcherBinPlacement.openingLeft(i),
                        width:
                            bounds.maxWidth * CatcherBinPlacement.openingWidth,
                        bottom:
                            bounds.maxHeight *
                            CatcherBinPlacement.containerBottom,
                        child: ColoredBox(
                          color: const Color(0xEC061C22),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _labels[i],
                              style: TextStyle(
                                color: _tints[i],
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DraftCatcherLanes extends CustomPainter {
  const _DraftCatcherLanes();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x237BB9C5);
    for (var lane = 1; lane < binSlots.length; lane++) {
      final x = size.width * lane * CatcherBinPlacement.laneWidth;
      for (var step = 0; step < 16; step++) {
        final y = size.height * (.21 + step * .036);
        canvas.drawLine(Offset(x, y), Offset(x, y + 5), paint);
      }
    }
    canvas.drawLine(
      Offset(size.width * .035, size.height * .79),
      Offset(size.width * .965, size.height * .79),
      paint..color = const Color(0x70EAAF60),
    );
  }

  @override
  bool shouldRepaint(_DraftCatcherLanes oldDelegate) => false;
}

class _DraftMazePainter extends CustomPainter {
  const _DraftMazePainter(this.accent);
  final Color accent;
  static const _path = {
    (1, 2),
    (2, 2),
    (3, 2),
    (3, 1),
    (4, 1),
    (5, 1),
    (3, 3),
    (4, 3),
    (5, 3),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 7;
    final paint = Paint();
    for (var y = 0; y < 5; y++) {
      for (var x = 0; x < 7; x++) {
        paint.color = _path.contains((x, y))
            ? Color.lerp(const Color(0xFFBDAF84), accent, .18)!
            : Color.lerp(
                const Color(0xFF153626),
                accent,
                .55 + .08 * ((x + y) % 3),
              )!;
        canvas.drawRect(
          Rect.fromLTWH(x * cell, y * cell, cell - 1, cell - 1),
          paint,
        );
      }
    }
    canvas.drawCircle(
      Offset(5.5 * cell, 1.5 * cell),
      cell * .22,
      paint..color = const Color(0xFF8CCBE4),
    );
    canvas.drawCircle(
      Offset(5.5 * cell, 3.5 * cell),
      cell * .22,
      paint..color = const Color(0xFFBBDC8C),
    );
  }

  @override
  bool shouldRepaint(_DraftMazePainter oldDelegate) =>
      oldDelegate.accent != accent;
}

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../waste_catcher/gameplay/sorting_audio.dart';
import '../data/settings_repository.dart';
import '../models/app_settings.dart';
import '../models/settings_defaults.dart';
import '../models/settings_enums.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(
    this.repository, {
    AppSettings initialSettings = SettingsDefaults.initial,
  }) : _state = initialSettings {
    SortingAudio.applyGlobalSettings(_state);
  }

  final SettingsRepository repository;

  AppSettings _state;
  bool _loaded = false;
  bool _resetting = false;
  String? _lastError;
  Timer? _debounce;
  bool _disposed = false;
  int _revision = 0;
  int _savedRevision = 0;

  AppSettings get state => _state;
  bool get loaded => _loaded;
  bool get resetting => _resetting;
  String? get lastError => _lastError;

  Future<void> load() async {
    try {
      final loaded = await repository.load();
      if (_disposed) return;
      _state = loaded;
      _loaded = true;
      _lastError = null;
      SortingAudio.applyGlobalSettings(_state);
      notifyListeners();
    } catch (_) {
      if (_disposed) return;
      _loaded = true;
      _lastError = 'Could not load saved preferences.';
      notifyListeners();
    }
  }

  Future<void> update(
    AppSettings Function(AppSettings current) transform, {
    bool debounce = false,
  }) async {
    final next = transform(_state);
    if (next == _state) return;
    _state = next;
    final revision = ++_revision;
    _lastError = null;
    SortingAudio.applyGlobalSettings(_state);
    notifyListeners();

    if (debounce) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 180), () {
        unawaited(_persist(next, revision));
      });
    } else {
      _debounce?.cancel();
      await _persist(next, revision);
    }
  }

  Future<void> setGraphicsPreset(GraphicsQualityPreset preset) =>
      update((s) => s.applyGraphicsPreset(preset));

  Future<void> flushPending() async {
    _debounce?.cancel();
    final revision = _revision;
    if (revision > _savedRevision) {
      await repository.save(_state);
      _savedRevision = revision;
    }
  }

  Future<bool> restoreDefaults() async {
    if (_resetting) return false;
    _resetting = true;
    _debounce?.cancel();
    notifyListeners();
    try {
      final defaults = await repository.resetDefaults();
      if (_disposed) return false;
      _state = defaults;
      _savedRevision = ++_revision;
      _lastError = null;
      SortingAudio.applyGlobalSettings(_state);
      return true;
    } catch (_) {
      if (_disposed) return false;
      _lastError = 'Could not restore default preferences.';
      return false;
    } finally {
      _resetting = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  Future<void> _persist(AppSettings snapshot, int revision) async {
    try {
      await repository.save(snapshot);
      if (revision > _savedRevision) _savedRevision = revision;
    } catch (_) {
      if (_disposed) return;
      _lastError = 'Could not save preferences.';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}

class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    required SettingsController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static SettingsController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'SettingsScope not found in widget tree.');
    return scope!.notifier!;
  }

  static SettingsController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<SettingsScope>()
        ?.notifier;
  }
}

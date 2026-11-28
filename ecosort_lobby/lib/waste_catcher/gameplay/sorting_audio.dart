import 'package:flutter/services.dart';

import '../../data/local_sorting_progress.dart';
import '../../settings/models/app_settings.dart';

final class SortingAudio {
  SortingAudio({this.gardenAmbience = false, this.labAmbience = false});

  static AppSettings? _globalSettings;

  static void applyGlobalSettings(AppSettings settings) {
    _globalSettings = settings;
  }

  final bool gardenAmbience, labAmbience;
  bool masterSound = true;
  bool sound = true;
  bool music = false;
  bool haptics = true;
  bool reducedMotion = false;
  bool interfaceSounds = true;
  double masterVolume = 0.85;
  double musicVolume = 0.70;
  double sfxVolume = 0.85;
  bool particlesEnabled = true;

  double get effectiveSfxVolume =>
      masterSound && sound ? (masterVolume * sfxVolume).clamp(0.0, 1.0) : 0.0;

  double get effectiveUiVolume =>
      masterSound && sound && interfaceSounds
          ? (masterVolume * sfxVolume).clamp(0.0, 1.0)
          : 0.0;

  double get effectiveMusicVolume =>
      masterSound && music ? (masterVolume * musicVolume).clamp(0.0, 1.0) : 0.0;

  void syncFromSettings(AppSettings settings) {
    masterSound = settings.masterAudioEnabled;
    masterVolume = settings.masterVolume;
    music = settings.musicEnabled;
    musicVolume = settings.musicVolume;
    sound = settings.sfxEnabled;
    sfxVolume = settings.sfxVolume;
    interfaceSounds = settings.interfaceSoundsEnabled;
    haptics = settings.hapticsEnabled;
    reducedMotion = settings.reducedMotionEnabled;
    particlesEnabled = settings.particlesEnabled;
  }

  AppSettings applyToSettings(AppSettings current) {
    return current.copyWith(
      masterAudioEnabled: masterSound,
      masterVolume: masterVolume,
      musicEnabled: music,
      musicVolume: musicVolume,
      sfxEnabled: sound,
      sfxVolume: sfxVolume,
      interfaceSoundsEnabled: interfaceSounds,
      hapticsEnabled: haptics,
      reducedMotionEnabled: reducedMotion,
      particlesEnabled: particlesEnabled,
    );
  }

  Future<void> prepare() async {
    final global = _globalSettings;
    if (global != null) {
      syncFromSettings(global);
    } else {
      final values = await _invoke<List<Object?>>('readPreferences');
      if (values != null && values.length >= 3) {
        sound = values[0] == true;
        music = values[1] == true;
        haptics = values[2] == true;
        if (values.length >= 5) {
          masterSound = values[3] == true;
          reducedMotion = values[4] == true;
        }
      }
    }
    await _invoke<void>('prepareAudio');
  }

  void preferences() {
    _invoke<void>('writePreferences', {
      'sound': sound,
      'music': music,
      'haptics': haptics,
      'masterSound': masterSound,
      'reducedMotion': reducedMotion,
    });
  }

  void cue(String name, {bool tactile = false}) {
    final isUiCue = name == 'button';
    final vol = isUiCue ? effectiveUiVolume : effectiveSfxVolume;
    if (vol > 0) {
      _invoke<void>('cue', {'name': name, 'volume': vol});
    }
    if (haptics && tactile) {
      HapticFeedback.selectionClick();
    }
  }

  void previewHaptic() {
    if (haptics) {
      HapticFeedback.mediumImpact();
    }
  }

  void playing(bool active) {
    final vol = effectiveMusicVolume;
    _invoke<void>(
      labAmbience ? 'labMusic' : gardenAmbience ? 'gardenMusic' : 'music',
      {'enabled': active && vol > 0, 'volume': vol},
    );
  }

  void updateMusicVolume() {
    _invoke<void>('setMusicVolume', effectiveMusicVolume);
  }

  void silence() => _invoke<void>('silence');
  void dispose() => _invoke<void>('releaseAudio');

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await AndroidSortingProgressStorage.channel.invokeMethod<T>(
        method,
        arguments,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

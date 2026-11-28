import 'dart:convert';

import 'package:flutter/services.dart';

import '../../data/local_sorting_progress.dart';
import '../models/app_settings.dart';
import '../models/settings_defaults.dart';
import 'settings_repository.dart';

final class AndroidSettingsStorage implements SettingsStorage {
  const AndroidSettingsStorage([this.profile = 'default']);

  final String profile;

  @override
  Future<String?> read() async {
    try {
      return await AndroidSortingProgressStorage.channel.invokeMethod<String>(
        'readSettings',
        profile,
      );
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> write(String value) async {
    try {
      await AndroidSortingProgressStorage.channel.invokeMethod<void>(
        'writeSettings',
        {'profile': profile, 'value': value},
      );
    } on MissingPluginException {
      return;
    }
  }
}

final class InMemorySettingsStorage implements SettingsStorage {
  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String value) async {
    _value = value;
  }
}

final class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this.storage, {this.syncLegacyPreferences = true});

  final SettingsStorage storage;
  final bool syncLegacyPreferences;
  Future<void> _pending = Future<void>.value();

  @override
  Future<AppSettings> load() async {
    await _pending;
    final raw = await storage.read();
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return AppSettings.fromJson(decoded);
        }
      } catch (_) {
        return SettingsDefaults.initial;
      }
    }
    if (syncLegacyPreferences) {
      final legacy = await _readLegacyPreferences();
      if (legacy != null) {
        return legacy;
      }
    }
    return SettingsDefaults.initial;
  }

  @override
  Future<void> save(AppSettings settings) {
    final write = _pending.then((_) async {
      final stamped = settings.copyWith(updatedAt: DateTime.now().toUtc());
      await storage.write(jsonEncode(stamped.toJson()));
      if (syncLegacyPreferences) {
        await _writeLegacyPreferences(stamped);
      }
    });
    _pending = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return write;
  }

  @override
  Future<AppSettings> resetDefaults() async {
    final defaults = SettingsDefaults.initial.copyWith(
      updatedAt: DateTime.now().toUtc(),
    );
    await save(defaults);
    return defaults;
  }

  Future<AppSettings?> _readLegacyPreferences() async {
    try {
      final values = await AndroidSortingProgressStorage.channel
          .invokeMethod<List<Object?>>('readPreferences');
      if (values == null || values.length < 3) return null;
      return SettingsDefaults.initial.copyWith(
        sfxEnabled: values[0] == true,
        musicEnabled: values[1] == true,
        hapticsEnabled: values[2] == true,
        masterAudioEnabled: values.length >= 4 ? values[3] == true : true,
        reducedMotionEnabled: values.length >= 5 ? values[4] == true : false,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _writeLegacyPreferences(AppSettings settings) async {
    try {
      await AndroidSortingProgressStorage.channel.invokeMethod<void>(
        'writePreferences',
        {
          'sound': settings.sfxEnabled,
          'music': settings.musicEnabled,
          'haptics': settings.hapticsEnabled,
          'masterSound': settings.masterAudioEnabled,
          'reducedMotion': settings.reducedMotionEnabled,
        },
      );
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}

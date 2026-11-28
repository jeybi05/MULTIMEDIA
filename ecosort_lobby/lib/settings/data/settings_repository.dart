import '../models/app_settings.dart';

abstract interface class SettingsStorage {
  Future<String?> read();
  Future<void> write(String value);
}

abstract interface class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
  Future<AppSettings> resetDefaults();
}

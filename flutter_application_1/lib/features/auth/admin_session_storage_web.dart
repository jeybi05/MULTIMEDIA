import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' as web;

LocalStorage adminSessionStorage(String projectUrl) =>
    _TabSessionStorage('ecosort-admin:${Uri.parse(projectUrl).origin}');

class _TabSessionStorage extends LocalStorage {
  const _TabSessionStorage(this.key);

  final String key;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => (await accessToken()) != null;

  @override
  Future<String?> accessToken() async {
    try {
      return web.window.sessionStorage.getItem(key);
    } catch (_) {
      // Some browser policies block storage. In-memory sign-in still works.
      return null;
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    web.window.sessionStorage.setItem(key, persistSessionString);
  }

  @override
  Future<void> removePersistedSession() async {
    web.window.sessionStorage.removeItem(key);
  }
}

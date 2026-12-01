import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import 'tab_storage.dart';

/// Persistencia segura de tokens (Keychain en iOS, Keystore en Android).
class TokenStorage {
  TokenStorage({TabStorage? tabStorage, bool? tabScoped})
      : _tabs = tabStorage ?? TabStorage(),
        _tabScoped = tabScoped ?? (kIsWeb && AppConfig.connectLocalAccounts);
  static const _kAccess = 'agecare_access_token';
  static const _kRefresh = 'agecare_refresh_token';

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  final TabStorage _tabs;
  final bool _tabScoped;

  Future<String?> get accessToken async =>
      _tabScoped ? _tabs.read(_kAccess) : await _storage.read(key: _kAccess);
  Future<String?> get refreshToken async =>
      _tabScoped ? _tabs.read(_kRefresh) : await _storage.read(key: _kRefresh);

  Future<void> save({required String access, required String refresh}) async {
    if (_tabScoped) {
      _tabs.write(_kAccess, access);
      _tabs.write(_kRefresh, refresh);
      return;
    }
    await _storage.write(key: _kAccess, value: access);
    await _storage.write(key: _kRefresh, value: refresh);
  }

  Future<bool> get hasSession async => (await refreshToken) != null;

  Future<void> clear() async {
    if (_tabScoped) {
      _tabs.remove(_kAccess);
      _tabs.remove(_kRefresh);
      return;
    }
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);
  }
}

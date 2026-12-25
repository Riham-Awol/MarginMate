import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Persists the refresh token and this installation's device id.
///
/// The short-lived access token is deliberately kept in memory only.
abstract interface class TokenStore {
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String token);
  Future<void> clearRefreshToken();

  /// Stable random id for this installation (created on first use).
  Future<String> deviceId();
}

/// Android Keystore-backed storage (encrypted at rest). In the browser, encrypted in the site's local storage.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _refreshKey = 'mm.refresh_token';
  static const _deviceKey = 'mm.device_id';
  String? _deviceIdCache;

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _refreshKey);

  @override
  Future<void> writeRefreshToken(String token) => _storage.write(key: _refreshKey, value: token);

  @override
  Future<void> clearRefreshToken() => _storage.delete(key: _refreshKey);

  @override
  Future<String> deviceId() async {
    if (_deviceIdCache != null) return _deviceIdCache!;
    var id = await _storage.read(key: _deviceKey);
    if (id == null) {
      id = '${kIsWeb ? 'web' : 'android'}-${const Uuid().v4()}';
      await _storage.write(key: _deviceKey, value: id);
    }
    return _deviceIdCache = id;
  }
}

/// In-memory implementation for tests.
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore({this.refreshToken, String? deviceId}) : _deviceId = deviceId ?? 'test-${const Uuid().v4()}';

  String? refreshToken;
  final String _deviceId;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> writeRefreshToken(String token) async => refreshToken = token;

  @override
  Future<void> clearRefreshToken() async => refreshToken = null;

  @override
  Future<String> deviceId() async => _deviceId;
}

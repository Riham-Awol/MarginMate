import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../core/config/app_config.dart';
import '../../../core/db/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models.dart';

/// Account & session operations against `/auth` and `/me`, with an on-device cache
/// so a signed-in user can open the app without internet.
class AuthRepository {
  AuthRepository(this._api, this._db);

  final ApiClient _api;
  final AppDatabase _db;

  static const _userKey = 'account.user';

  Future<SessionData> register({required String fullName, required String email, required String password, required String locale, String? phone}) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/register',
      auth: false,
      body: {
        'fullName': fullName,
        'email': email,
        'password': password,
        'preferredLocale': locale,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'deviceId': await _api.tokens.deviceId(),
      },
    );
    return _startSession(data);
  }

  Future<SessionData> login({required String email, required String password}) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/login',
      auth: false,
      body: {'email': email, 'password': password, 'deviceId': await _api.tokens.deviceId()},
    );
    return _startSession(data);
  }

  Future<SessionData> _startSession(Map<String, dynamic> data) async {
    await _api.setSession(accessToken: data['accessToken'] as String, refreshToken: data['refreshToken'] as String);
    final session = SessionData(
      user: AppUser.fromJson(data['user'] as Map<String, dynamic>),
      businesses: [for (final b in data['businesses'] as List<dynamic>) BusinessSummary.fromJson(b as Map<String, dynamic>)],
    );
    await _cache(session);
    _registerDeviceQuietly();
    return session;
  }

  /// Restores the session at app start.
  /// Returns null when signed out. When the server can't be reached, returns the cached
  /// session marked `offline` so the user can keep working.
  Future<SessionData?> restore() async {
    if (await _api.tokens.readRefreshToken() == null) return null;
    try {
      if (!await _api.refreshSession()) return null;
      final session = await me();
      _registerDeviceQuietly();
      return session;
    } on ApiException catch (e) {
      if (!e.isConnectivity) rethrow;
      return _cachedSession();
    }
  }

  Future<SessionData?> _cachedSession() async {
    final userJson = await _db.readJson(_userKey);
    if (userJson == null) return null;
    final businesses = await _db.allBusinesses();
    return SessionData(
      user: AppUser.fromJson(userJson),
      businesses: [for (final b in businesses) BusinessSummary(id: b.id, name: b.name, baseCurrency: b.baseCurrency, role: b.role)],
      offline: true,
    );
  }

  /// Fresh profile + business list from the server (also refreshes the cache).
  Future<SessionData> me() async {
    final data = await _api.get<Map<String, dynamic>>('/me');
    final session = SessionData(
      user: AppUser.fromJson(data['user'] as Map<String, dynamic>),
      businesses: [for (final b in data['businesses'] as List<dynamic>) BusinessSummary.fromJson(b as Map<String, dynamic>)],
    );
    await _cache(session);
    return session;
  }

  Future<void> _cache(SessionData s) async {
    await _db.writeJson(_userKey, s.user.toJson());
    // Full business details are cached by BusinessRepository; keep summaries consistent here.
    final existing = {for (final b in await _db.allBusinesses()) b.id: b};
    await _db.replaceBusinesses([
      for (final b in s.businesses)
        {
          'id': b.id,
          'name': b.name,
          'baseCurrency': b.baseCurrency,
          'role': b.role,
          'countryCode': existing[b.id]?.countryCode ?? '',
          'timezone': existing[b.id]?.timezone ?? 'UTC',
          'version': existing[b.id]?.version ?? 1,
        },
    ]);
  }

  /// Signs out this device. Local data is removed even if the server can't be reached.
  Future<void> logout() async {
    final refreshToken = await _api.tokens.readRefreshToken();
    try {
      if (refreshToken != null && _api.hasAccessToken) await _api.post<void>('/auth/logout', body: {'refreshToken': refreshToken});
    } on ApiException {
      // Best effort: the token is discarded locally either way and expires on the server.
    }
    await _api.clearSession();
    await _db.clearAccountData();
  }

  /// Signs out every device. Requires a connection (the server must revoke the sessions).
  Future<void> logoutAll() async {
    await _api.post<void>('/auth/logout-all');
    await _api.clearSession();
    await _db.clearAccountData();
  }

  Future<void> verifyEmail(String code) => _api.post<void>('/auth/verify-email', body: {'code': code});

  Future<void> resendVerification() => _api.post<void>('/auth/resend-verification');

  Future<void> forgotPassword(String email) => _api.post<void>('/auth/forgot-password', auth: false, body: {'email': email});

  Future<void> resetPassword({required String email, required String code, required String newPassword}) =>
      _api.post<void>('/auth/reset-password', auth: false, body: {'email': email, 'code': code, 'newPassword': newPassword});

  Future<AppUser> updateProfile({String? fullName, String? phone, String? preferredLocale}) async {
    final data = await _api.patch<Map<String, dynamic>>(
      '/me',
      body: {'fullName': ?fullName, if (phone != null) 'phone': phone.isEmpty ? null : phone, 'preferredLocale': ?preferredLocale},
    );
    final user = AppUser.fromJson(data);
    await _db.writeJson(_userKey, user.toJson());
    return user;
  }

  /// Changes the password. The server signs out other devices and returns a new session for this one.
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/me/change-password',
      body: {'currentPassword': currentPassword, 'newPassword': newPassword, 'deviceId': await _api.tokens.deviceId()},
    );
    await _api.setSession(accessToken: data['accessToken'] as String, refreshToken: data['refreshToken'] as String);
  }

  Future<List<Invitation>> invitations() async {
    final data = await _api.get<List<dynamic>>('/me/invitations');
    return [for (final i in data) Invitation.fromJson(i as Map<String, dynamic>)];
  }

  Future<void> acceptInvitation(String invitationId) => _api.post<void>('/me/invitations/$invitationId/accept');

  /// Registers the device (order-number prefix, app version). Failures are ignored: it is retried next start.
  void _registerDeviceQuietly() {
    () async {
      try {
        await _api.post<void>(
          '/me/devices',
          body: {'deviceId': await _api.tokens.deviceId(), 'platform': kIsWeb ? 'web' : 'android', 'appVersion': AppConfig.appVersion},
        );
      } on Object {
        // Not critical for using the app.
      }
    }();
  }
}

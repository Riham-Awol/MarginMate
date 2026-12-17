import 'dart:async';

import 'package:dio/dio.dart';

import '../auth/token_store.dart';
import 'api_exception.dart';

/// HTTP client for the MarginMate API.
///
/// - Adds the access token to every request.
/// - On `401`, refreshes the session **once** (concurrent requests share one refresh) and retries.
/// - Refresh tokens rotate: every refresh stores the new token.
/// - If refresh is rejected, the session is cleared and [onSessionExpired] fires.
///   If refresh fails only because the network is down, the session is kept.
/// - Unwraps the `{ data, meta }` envelope and converts failures into [ApiException].
class ApiClient {
  ApiClient({required String baseUrl, required this.tokens, this.onSessionExpired, HttpClientAdapter? adapter, Duration? connectTimeout, Duration? receiveTimeout})
      : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: connectTimeout ?? const Duration(seconds: 15),
            receiveTimeout: receiveTimeout ?? const Duration(seconds: 30),
            contentType: Headers.jsonContentType,
            responseType: ResponseType.json,
          ),
        ) {
    if (adapter != null) dio.httpClientAdapter = adapter;
    dio.interceptors.add(InterceptorsWrapper(onRequest: _onRequest, onError: _onError));
  }

  final Dio dio;
  final TokenStore tokens;

  /// Called when the server rejects the refresh token (signed out elsewhere, revoked, expired).
  void Function()? onSessionExpired;

  String? _accessToken;
  Future<bool>? _refreshing;

  bool get hasAccessToken => _accessToken != null;

  /// Stores tokens from a login/register/refresh/change-password response.
  Future<void> setSession({required String accessToken, required String refreshToken}) async {
    _accessToken = accessToken;
    await tokens.writeRefreshToken(refreshToken);
  }

  Future<void> clearSession() async {
    _accessToken = null;
    await tokens.clearRefreshToken();
  }

  Future<void> _onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    options.headers['X-Device-Id'] = await tokens.deviceId();
    final token = _accessToken;
    if (token != null && options.extra['noAuth'] != true) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  Future<void> _onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final isAuthFailure = err.response?.statusCode == 401;
    final canRetry = options.extra['noAuth'] != true && options.extra['retried'] != true;
    if (!isAuthFailure || !canRetry) return handler.next(err);

    final ok = await refreshSession();
    if (!ok) return handler.next(err);
    try {
      options.extra['retried'] = true;
      options.headers['Authorization'] = 'Bearer $_accessToken';
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Exchanges the stored refresh token for a new session. Concurrent callers share one call.
  /// Returns false if there is no session or the server rejected it.
  /// Throws [ApiException] with a connectivity code if the server could not be reached.
  Future<bool> refreshSession() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<bool> _doRefresh() async {
    final refreshToken = await tokens.readRefreshToken();
    if (refreshToken == null) return false;
    try {
      final res = await dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken, 'deviceId': await tokens.deviceId()},
        options: Options(extra: {'noAuth': true}),
      );
      final data = res.data!['data'] as Map<String, dynamic>;
      await setSession(accessToken: data['accessToken'] as String, refreshToken: data['refreshToken'] as String);
      return true;
    } on DioException catch (e) {
      final ex = ApiException.fromDio(e);
      if (ex.isConnectivity) throw ex;
      await clearSession();
      onSessionExpired?.call();
      return false;
    }
  }

  Future<T> _send<T>(Future<Response<dynamic>> Function() call) async {
    try {
      final res = await call();
      final body = res.data;
      if (body is Map<String, dynamic> && body.containsKey('data')) return body['data'] as T;
      return body as T;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) => _send<T>(() => dio.get<dynamic>(path, queryParameters: query));

  Future<T> post<T>(String path, {Object? body, String? idempotencyKey, bool auth = true}) => _send<T>(
        () => dio.post<dynamic>(
          path,
          data: body,
          options: Options(headers: {'Idempotency-Key': ?idempotencyKey}, extra: {if (!auth) 'noAuth': true}),
        ),
      );

  /// GET a list endpoint and also return `meta.nextCursor` (null on the last page).
  Future<(List<dynamic>, String?)> getPage(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await dio.get<dynamic>(path, queryParameters: query);
      final body = res.data as Map<String, dynamic>;
      final meta = body['meta'];
      return (body['data'] as List<dynamic>, meta is Map<String, dynamic> ? meta['nextCursor'] as String? : null);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST raw bytes (file upload) with the given content type.
  Future<T> postBytes<T>(String path, List<int> bytes, {required String contentType}) => _send<T>(
        () => dio.post<dynamic>(
          path,
          data: Stream.fromIterable([bytes]),
          options: Options(contentType: contentType, headers: {Headers.contentLengthHeader: bytes.length}),
        ),
      );

  /// GET a binary response (e.g. a product image).
  Future<List<int>> getBytes(String path) async {
    try {
      final res = await dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes));
      return res.data ?? const [];
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<T> patch<T>(String path, {Object? body}) => _send<T>(() => dio.patch<dynamic>(path, data: body));

  Future<T> delete<T>(String path, {Object? body}) => _send<T>(() => dio.delete<dynamic>(path, data: body));
}

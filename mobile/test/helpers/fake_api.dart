import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A recorded request.
class FakeRequest {
  FakeRequest(this.method, this.path, this.headers, this.body, [this.query = const {}]);

  final String method;
  final String path;
  final Map<String, dynamic> headers;
  final Map<String, dynamic>? body;
  final Map<String, String> query;
}

/// A canned response.
class FakeResponse {
  const FakeResponse(this.status, [this.json]);

  /// Success envelope `{ data: ... }`.
  factory FakeResponse.ok(Object? data, {int status = 200}) => FakeResponse(status, {'data': data});

  /// Error envelope as produced by the backend error handler.
  factory FakeResponse.error(int status, String code, {Object? details}) => FakeResponse(status, {
    'error': {'code': code, 'message': code, 'details': ?details, 'requestId': 'test'},
  });

  final int status;
  final Object? json;
}

typedef FakeHandler = Future<FakeResponse> Function(FakeRequest request);

/// In-memory HTTP adapter for [Dio]: routes by "METHOD /path" and records every request.
/// Throws [DioException] (connection error) for [offline] to simulate no internet.
class FakeApi implements HttpClientAdapter {
  final Map<String, FakeHandler> _routes = {};
  final List<FakeRequest> requests = [];
  bool offline = false;

  /// Handles requests with no exact route (e.g. paths containing generated ids). Default: 404.
  FakeHandler? fallback;

  void on(String method, String path, FakeHandler handler) => _routes['${method.toUpperCase()} $path'] = handler;

  void reply(String method, String path, FakeResponse response) => on(method, path, (_) async => response);

  List<FakeRequest> calls(String method, String path) => [
    for (final r in requests)
      if (r.method == method && r.path == path) r,
  ];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (offline) throw DioException.connectionError(requestOptions: options, reason: 'offline (test)');
    final path = options.uri.path.replaceFirst(RegExp(r'^/api/v1'), '');
    final data = options.data;
    final body = data is Map<String, dynamic> ? data : (data is String && data.isNotEmpty ? jsonDecode(data) as Map<String, dynamic> : null);
    final request = FakeRequest(options.method, path, Map.of(options.headers), body, options.uri.queryParameters);
    requests.add(request);
    final handler = _routes['${options.method} $path'];
    final res = handler != null
        ? await handler(request)
        : fallback != null
        ? await fallback!(request)
        : FakeResponse.error(404, 'ROUTE_NOT_FOUND');
    if (res.json == null) return ResponseBody.fromString('', res.status);
    return ResponseBody.fromString(
      jsonEncode(res.json),
      res.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const testBaseUrl = 'http://api.test/api/v1';

Map<String, dynamic> userJson({bool verified = false, String name = 'Hana Tesfaye', String email = 'hana@example.com'}) => {
  'id': '00000000-0000-4000-8000-000000000001',
  'email': email,
  'fullName': name,
  'phone': null,
  'preferredLocale': 'en',
  'emailVerified': verified,
};

Map<String, dynamic> businessJson({String id = '00000000-0000-4000-8000-0000000000b1', String name = 'Hana Boutique'}) => {
  'id': id,
  'name': name,
  'businessType': 'CLOTHING',
  'countryCode': 'ET',
  'baseCurrency': 'ETB',
  'timezone': 'Africa/Addis_Ababa',
  'defaultLocale': 'en',
  'version': 1,
  'role': 'OWNER',
};

Map<String, dynamic> authJson({List<Map<String, dynamic>> businesses = const [], bool verified = false}) => {
  'accessToken': 'access-1',
  'refreshToken': 'refresh-1',
  'user': userJson(verified: verified),
  'businesses': businesses,
};

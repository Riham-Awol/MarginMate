import 'package:dio/dio.dart';

/// Any failure talking to the API, normalised.
///
/// [code] is the server's stable error code (e.g. `INVALID_CREDENTIALS`) or one of the
/// client-side codes below. The UI translates codes into the user's language.
class ApiException implements Exception {
  const ApiException({required this.code, required this.message, this.statusCode, this.details, this.requestId});

  /// Client-side codes.
  static const network = 'NETWORK_ERROR';
  static const timeout = 'TIMEOUT';
  static const unknown = 'UNKNOWN_ERROR';
  static const sessionExpired = 'SESSION_EXPIRED';

  final String code;
  final String message;
  final int? statusCode;
  final Object? details;
  final String? requestId;

  /// True when the server could not be reached (offline, DNS, timeout) — retrying later may work.
  bool get isConnectivity => code == network || code == timeout;

  /// Field errors from a `VALIDATION_ERROR` response: `{ path: message }` for the request body.
  Map<String, String> get fieldErrors {
    final d = details;
    if (code != 'VALIDATION_ERROR' || d is! List) return const {};
    return {
      for (final e in d.whereType<Map<String, dynamic>>())
        if (e['location'] == 'body') (e['path'] as String? ?? ''): (e['message'] as String? ?? ''),
    };
  }

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    final data = response?.data;
    if (data is Map<String, dynamic> && data['error'] is Map<String, dynamic>) {
      final err = data['error'] as Map<String, dynamic>;
      return ApiException(
        code: err['code'] as String? ?? unknown,
        message: err['message'] as String? ?? 'Request failed',
        statusCode: response?.statusCode,
        details: err['details'],
        requestId: err['requestId'] as String?,
      );
    }
    return switch (e.type) {
      DioExceptionType.connectionTimeout || DioExceptionType.sendTimeout || DioExceptionType.receiveTimeout =>
        const ApiException(code: timeout, message: 'The server took too long to answer.'),
      DioExceptionType.connectionError => const ApiException(code: network, message: 'Could not reach the server.'),
      DioExceptionType.unknown when e.error is Exception && response == null =>
        const ApiException(code: network, message: 'Could not reach the server.'),
      _ => ApiException(code: unknown, message: e.message ?? 'Request failed', statusCode: response?.statusCode),
    };
  }

  @override
  String toString() => 'ApiException($code, $statusCode): $message';
}

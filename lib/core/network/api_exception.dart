import 'package:dio/dio.dart';

enum ApiErrorKind { noConnection, timeout, server, badResponse, cancelled, unknown }

/// What the UI gets when a request fails. The screens translate [kind] into a localized message.
class ApiException implements Exception {
  final ApiErrorKind kind;
  final int? statusCode;

  const ApiException(this.kind, {this.statusCode});

  /// Turns every [DioException] type into one of our kinds.
  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiErrorKind.timeout);
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorKind.noConnection);
      case DioExceptionType.badResponse:
        return ApiException(ApiErrorKind.server, statusCode: e.response?.statusCode);
      case DioExceptionType.cancel:
        return const ApiException(ApiErrorKind.cancelled);
      case DioExceptionType.badCertificate:
        return const ApiException(ApiErrorKind.unknown);
      case DioExceptionType.unknown:
        // In a browser a blocked (CORS) or offline request ends up here without any response.
        return e.response == null
            ? const ApiException(ApiErrorKind.noConnection)
            : ApiException(ApiErrorKind.server, statusCode: e.response?.statusCode);
    }
  }

  @override
  String toString() => 'ApiException($kind, $statusCode)';
}

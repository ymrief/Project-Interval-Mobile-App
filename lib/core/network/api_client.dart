import 'dart:io' show SocketException;

import 'package:dio/dio.dart';
import 'package:interval_app/core/network/api_envelope.dart';
import 'package:interval_app/core/network/api_exception.dart';

/// Mengubah `data` dari amplop menjadi model. Boleh melempar apa saja;
/// [ApiClient] membungkusnya menjadi [UnknownFailure].
typedef JsonParser<T> = T Function(Object? data);

/// Satu-satunya pintu ke backend. Semua kegagalan keluar sebagai [ApiFailure].
///
/// Menerima [Dio] dari luar agar Tahap 3 bisa memasang interceptor Bearer
/// tanpa mengubah kelas ini, dan agar test bisa memakai adapter palsu.
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(
      String path, {
        Map<String, Object?>? query,
        required JsonParser<T> parse,
      }) =>
      _request('GET', path, query: query, parse: parse);

  Future<T> post<T>(
      String path, {
        Object? body,
        Map<String, Object?>? query,
        required JsonParser<T> parse,
      }) =>
      _request('POST', path, body: body, query: query, parse: parse);

  Future<T> patch<T>(
      String path, {
        Object? body,
        Map<String, Object?>? query,
        required JsonParser<T> parse,
      }) =>
      _request('PATCH', path, body: body, query: query, parse: parse);

  /// Untuk endpoint yang menjawab 204 (tanpa body) atau yang datanya diabaikan:
  /// DELETE, logout.
  Future<void> send(
      String method,
      String path, {
        Object? body,
        Map<String, Object?>? query,
      }) async {
    await _execute(method, path, body: body, query: query);
  }

  Future<T> _request<T>(
      String method,
      String path, {
        Object? body,
        Map<String, Object?>? query,
        required JsonParser<T> parse,
      }) async {
    final envelope = await _execute(method, path, body: body, query: query);
    try {
      return parse(envelope.data);
    } on Object catch (e) {
      // Status 2xx tetapi bentuk data tidak sesuai kontrak: bug klien/kontrak,
      // bukan masalah jaringan. Jangan bocorkan TypeError ke layar.
      throw UnknownFailure(message: 'Format respons tidak sesuai: $e');
    }
  }

  Future<ApiEnvelope> _execute(
      String method,
      String path, {
        Object? body,
        Map<String, Object?>? query,
      }) async {
    try {
      final response = await _dio.request<Object?>(
        path,
        data: body,
        // Parameter filter opsional bernilai null tidak boleh ikut terkirim.
        queryParameters: query == null
            ? null
            : {
          for (final e in query.entries)
            if (e.value != null) e.key: e.value,
        },
        options: Options(method: method),
      );
      return ApiEnvelope.tryParse(response.data) ?? ApiEnvelope.empty;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}

/// Dipisah sebagai fungsi publik supaya bisa dipakai interceptor di Tahap 3
/// dan diuji sendiri.
ApiFailure mapDioException(DioException e) {

  // Interceptor (mis. refresh token gagal) bisa menyelipkan ApiFailure yang
  // sudah jadi; teruskan apa adanya, jangan dipetakan ulang.
  final inner = e.error;
  if (inner is ApiFailure) return inner;

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.connectionError:
    case DioExceptionType.badCertificate:
      return NetworkFailure(message: e.message);
    case DioExceptionType.cancel:
      return const UnknownFailure(message: 'Request dibatalkan');
    case DioExceptionType.badResponse:
      {
        final response = e.response;
        if (response == null) return UnknownFailure(message: e.message);
        return _failureFromResponse(response);
      }
    case DioExceptionType.unknown:
      if (e.error is SocketException) return NetworkFailure(message: e.message);
      return UnknownFailure(message: e.message ?? e.error?.toString());
  }
}

ApiFailure _failureFromResponse(Response<dynamic> response) {
  final status = response.statusCode ?? 0;
  final envelope = ApiEnvelope.tryParse(response.data);
  final message = envelope?.message;
  final fieldErrors = envelope?.errors ?? const <String, String>{};

  switch (status) {
    case 400:
      return BadRequestFailure(message: message, statusCode: status);
    case 401:
      return UnauthorizedFailure(message: message, statusCode: status);
    case 403:
      return ForbiddenFailure(message: message, statusCode: status);
    case 404:
      return NotFoundFailure(message: message, statusCode: status);
    case 409:
      return ConflictFailure(
        message: message,
        statusCode: status,
        fieldErrors: fieldErrors,
      );
    case 422:
      return ValidationFailure(
        message: message,
        statusCode: status,
        fieldErrors: fieldErrors,
      );
    case 429:
      return RateLimitedFailure(
        message: message,
        statusCode: status,
        retryAfter: _parseRetryAfter(response.headers.value('retry-after')),
      );
  }
  if (status >= 500) return ServerFailure(message: message, statusCode: status);
  return UnknownFailure(message: message, statusCode: status);
}

/// Backend mengirim `Retry-After` dalam detik. Format tanggal HTTP (yang juga
/// sah menurut standar) tidak dipakai backend, jadi dianggap tidak terbaca.
Duration? _parseRetryAfter(String? raw) {
  final seconds = int.tryParse(raw?.trim() ?? '');
  if (seconds == null || seconds < 0) return null;
  return Duration(seconds: seconds);
}
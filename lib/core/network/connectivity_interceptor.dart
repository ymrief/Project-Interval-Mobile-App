import 'dart:io' show SocketException;

import 'package:dio/dio.dart';

/// Melaporkan apakah server terjangkau, berdasarkan hasil request sungguhan.
/// Server yang menjawab (walau dengan error 4xx atau 5xx) berarti jaringan
/// tersambung; hanya gagal menyambung atau timeout yang dianggap tanpa jaringan.
class ConnectivityInterceptor extends Interceptor {
  ConnectivityInterceptor(this._report);

  final void Function({required bool online}) _report;

  static const _unreachableTypes = {
    DioExceptionType.connectionTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.connectionError,
  };

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    _report(online: true);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final unreachable = err.response == null &&
        (_unreachableTypes.contains(err.type) ||
            (err.type == DioExceptionType.unknown && err.error is SocketException));
    _report(online: !unreachable);
    handler.next(err);
  }
}
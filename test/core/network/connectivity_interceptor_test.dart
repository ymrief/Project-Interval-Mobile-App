import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/connectivity_interceptor.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this._respond);

  final ResponseBody Function(RequestOptions options) _respond;

  @override
  Future<ResponseBody> fetch(
      RequestOptions options,
      Stream<Uint8List>? requestStream,
      Future<void>? cancelFuture,
      ) async =>
      _respond(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status) => ResponseBody.fromString(
  jsonEncode({'success': status < 400, 'message': 'x', 'data': null}),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  late List<bool> reports;

  setUp(() => reports = []);

  Dio dio(ResponseBody Function(RequestOptions) respond) => Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = _Adapter(respond)
    ..interceptors.add(ConnectivityInterceptor(({required online}) => reports.add(online)));

  Future<void> call(Dio dio) async {
    try {
      await dio.get<dynamic>('/x');
    } on DioException {
      // diharapkan pada kasus gagal
    }
  }

  test('respons sukses: tersambung', () async {
    await call(dio((_) => _json(200)));

    expect(reports, [true]);
  });

  test('server menjawab dengan error (4xx dan 5xx): tetap tersambung', () async {
    await call(dio((_) => _json(404)));
    await call(dio((_) => _json(500)));

    expect(reports, [true, true]);
  });

  test('gagal menyambung: tanpa jaringan', () async {
    await call(
      dio(
            (o) => throw DioException(
          requestOptions: o,
          type: DioExceptionType.connectionError,
          error: const SocketException('putus'),
        ),
      ),
    );

    expect(reports, [false]);
  });

  test('timeout: tanpa jaringan', () async {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      await call(dio((o) => throw DioException(requestOptions: o, type: type)));
    }

    expect(reports, [false, false, false]);
  });

  test('SocketException yang dibungkus tipe unknown: tanpa jaringan', () async {
    await call(
      dio(
            (o) => throw DioException(
          requestOptions: o,
          type: DioExceptionType.unknown,
          error: const SocketException('x'),
        ),
      ),
    );

    expect(reports, [false]);
  });

  test('pulih: gagal lalu berhasil dilaporkan berurutan', () async {
    var fail = true;
    final d = dio((o) {
      if (fail) {
        throw DioException(requestOptions: o, type: DioExceptionType.connectionError);
      }
      return _json(200);
    });

    await call(d);
    fail = false;
    await call(d);

    expect(reports, [false, true]);
  });
}
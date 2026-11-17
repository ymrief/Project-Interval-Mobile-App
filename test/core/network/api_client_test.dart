import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/api_exception.dart';

/// Adapter palsu: tidak ada jaringan, respons ditentukan test.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._respond);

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

ApiClient _clientWith(ResponseBody Function(RequestOptions) respond) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = _FakeAdapter(respond);
  return ApiClient(dio);
}

ResponseBody _json(
    int status,
    Object? body, {
      Map<String, List<String>> headers = const {},
    }) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        ...headers,
      },
    );

Map<String, Object?> _failureBody(
    String message, [
      Map<String, String>? errors,
    ]) =>
    {'success': false, 'message': message, 'errors': errors};

void main() {
  group('respons sukses', () {
    test('200 membaca data dari amplop', () async {
      final client = _clientWith(
            (_) => _json(200, {
          'success': true,
          'message': 'OK',
          'data': {'name': 'Budi'},
        }),
      );

      final name = await client.get(
        '/api/users/me',
        parse: (data) => (data as Map<String, dynamic>)['name'] as String,
      );

      expect(name, 'Budi');
    });

    test('204 tanpa body: parse menerima null', () async {
      final client = _clientWith((_) => ResponseBody.fromString('', 204));

      final value = await client.get<Object?>('/api/x', parse: (data) => data);

      expect(value, isNull);
    });

    test('send() menyelesaikan 204 tanpa error', () async {
      final client = _clientWith((_) => ResponseBody.fromString('', 204));

      await expectLater(client.send('DELETE', '/api/devices/1'), completes);
    });

    test('parameter query null tidak ikut terkirim', () async {
      late Uri sent;
      final client = _clientWith((options) {
        sent = options.uri;
        return _json(200, {'success': true, 'data': null});
      });

      await client.get(
        '/api/medication-logs',
        query: {'page': 0, 'size': 20, 'status': null},
        parse: (_) => 0,
      );

      expect(sent.queryParameters, {'page': '0', 'size': '20'});
    });
  });

  group('pemetaan status error', () {
    final cases = <int, Matcher>{
      400: isA<BadRequestFailure>(),
      401: isA<UnauthorizedFailure>(),
      403: isA<ForbiddenFailure>(),
      404: isA<NotFoundFailure>(),
      500: isA<ServerFailure>(),
      503: isA<ServerFailure>(),
    };

    cases.forEach((status, matcher) {
      test('$status', () async {
        final client = _clientWith((_) => _json(status, _failureBody('x')));

        await expectLater(
          client.get('/api/x', parse: (_) => 0),
          throwsA(matcher),
        );
      });
    });

    test('409 membawa fieldErrors', () async {
      final client = _clientWith(
            (_) => _json(
          409,
          _failureBody('Email already registered', {
            'email': 'Email already registered',
          }),
        ),
      );

      await expectLater(
        client.post('/api/auth/register', body: {'a': 1}, parse: (_) => 0),
        throwsA(
          isA<ConflictFailure>().having(
                (f) => f.fieldErrors['email'],
            'errors.email',
            'Email already registered',
          ),
        ),
      );
    });

    test('422 membawa fieldErrors termasuk kunci elemen daftar', () async {
      final client = _clientWith(
            (_) => _json(
          422,
          _failureBody('Validation failed', {
            'name': 'Name is required',
            'times[0].dayOfWeek': 'Value must be one of: MONDAY, TUESDAY',
          }),
        ),
      );

      await expectLater(
        client.post('/api/medications', body: {}, parse: (_) => 0),
        throwsA(
          isA<ValidationFailure>()
              .having((f) => f.fieldErrors['name'], 'name', 'Name is required')
              .having(
                (f) => f.fieldErrors['times[0].dayOfWeek'],
            'times[0].dayOfWeek',
            'Value must be one of: MONDAY, TUESDAY',
          ),
        ),
      );
    });

    test('422 aturan bisnis: errors null, pesan server dipertahankan', () async {
      final client = _clientWith(
            (_) => _json(422, _failureBody('Cannot revert after MISSED window')),
      );

      await expectLater(
        client.patch('/api/medication-logs/1', body: {}, parse: (_) => 0),
        throwsA(
          isA<ValidationFailure>()
              .having((f) => f.fieldErrors, 'fieldErrors', isEmpty)
              .having(
                (f) => f.message,
            'message',
            'Cannot revert after MISSED window',
          ),
        ),
      );
    });

    test('429 membaca Retry-After dalam detik', () async {
      final client = _clientWith(
            (_) => _json(
          429,
          _failureBody('Too many attempts'),
          headers: {
            'retry-after': ['30'],
          },
        ),
      );

      await expectLater(
        client.post('/api/auth/login', body: {}, parse: (_) => 0),
        throwsA(
          isA<RateLimitedFailure>().having(
                (f) => f.retryAfter,
            'retryAfter',
            const Duration(seconds: 30),
          ),
        ),
      );
    });

    test('429 tanpa header Retry-After: retryAfter null', () async {
      final client = _clientWith(
            (_) => _json(429, _failureBody('Too many attempts')),
      );

      await expectLater(
        client.post('/api/auth/login', body: {}, parse: (_) => 0),
        throwsA(
          isA<RateLimitedFailure>().having(
                (f) => f.retryAfter,
            'retryAfter',
            isNull,
          ),
        ),
      );
    });

    test('502 berisi HTML dari proxy dipetakan ke ServerFailure', () async {
      final client = _clientWith(
            (_) => ResponseBody.fromString(
          '<html>Bad Gateway</html>',
          502,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        ),
      );

      await expectLater(
        client.get('/api/x', parse: (_) => 0),
        throwsA(isA<ServerFailure>()),
      );
    });
  });

  group('kegagalan jaringan', () {
    test('koneksi ditolak dipetakan ke NetworkFailure', () async {
      final client = _clientWith(
            (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const SocketException('Connection refused'),
        ),
      );

      await expectLater(
        client.get('/api/x', parse: (_) => 0),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('timeout dipetakan ke NetworkFailure', () async {
      final client = _clientWith(
            (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        ),
      );

      await expectLater(
        client.get('/api/x', parse: (_) => 0),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  test('data tidak sesuai kontrak dipetakan ke UnknownFailure', () async {
    final client = _clientWith(
          (_) => _json(200, {'success': true, 'message': 'OK', 'data': null}),
    );

    await expectLater(
      client.get(
        '/api/x',
        parse: (data) => (data as Map<String, dynamic>)['name'] as String,
      ),
      throwsA(isA<UnknownFailure>()),
    );
  });
}
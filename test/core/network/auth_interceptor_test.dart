import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/auth_interceptor.dart';
import 'package:interval_app/core/network/token_refresher.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';

import '../../helpers/in_memory_token_storage.dart';

enum _RefreshMode { ok, unauthorized, networkError }

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, Object?> _failure(String message) =>
    {'success': false, 'message': message, 'errors': null};

/// Server palsu yang meniru aturan backend: access token tertentu yang sah,
/// refresh token satu kali pakai, dan pemakaian ulang dihitung sebagai pencurian.
class _FakeServer implements HttpClientAdapter {
  String validAccess = 'access-valid';
  String validRefresh = 'refresh-1';
  _RefreshMode refreshMode = _RefreshMode.ok;
  int refreshCalls = 0;
  int reuseDetections = 0;
  int _generation = 1;
  final List<Object?> logoutBodies = [];
  final List<String?> loginAuthHeaders = [];

  bool _authorized(RequestOptions o) =>
      o.headers['Authorization'] == 'Bearer $validAccess';

  @override
  Future<ResponseBody> fetch(
      RequestOptions options,
      Stream<Uint8List>? requestStream,
      Future<void>? cancelFuture,
      ) async {
    switch (options.path) {
      case '/api/auth/refresh':
        return _refresh(options);
      case '/api/auth/login':
        loginAuthHeaders.add(options.headers['Authorization'] as String?);
        return _json(401, _failure('Email or password is incorrect'));
      case '/api/auth/logout':
        logoutBodies.add(options.data);
        return _authorized(options)
            ? _json(200, {'success': true, 'message': 'OK', 'data': null})
            : _json(401, _failure('Unauthorized'));
      default:
        return _authorized(options)
            ? _json(200, {
          'success': true,
          'message': 'OK',
          'data': {'ok': true},
        })
            : _json(401, _failure('Unauthorized'));
    }
  }

  Future<ResponseBody> _refresh(RequestOptions options) async {
    refreshCalls++;
    // Jeda nyata agar request lain sempat ikut menerima 401 selama refresh berjalan.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    switch (refreshMode) {
      case _RefreshMode.networkError:
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const SocketException('putus'),
        );
      case _RefreshMode.unauthorized:
        return _json(401, _failure('Refresh token is invalid or expired'));
      case _RefreshMode.ok:
        final sent = (options.data as Map)['refreshToken'];
        if (sent != validRefresh) {
          reuseDetections++; // backend asli akan mencabut semua sesi
          return _json(401, _failure('Refresh token is invalid or expired'));
        }
        _generation++;
        validAccess = 'access-$_generation';
        validRefresh = 'refresh-$_generation';
        return _json(200, {
          'success': true,
          'message': 'OK',
          'data': {
            'accessToken': validAccess,
            'tokenType': 'Bearer',
            'expiresIn': 900,
            'refreshToken': validRefresh,
          },
        });
    }
  }

  @override
  void close({bool force = false}) {}
}

class _Harness {
  _Harness._(this.server, this.store, this.client, this.refresher, this._expired);

  final _FakeServer server;
  final AuthTokenStore store;
  final ApiClient client;
  final TokenRefresher refresher;
  final List<int> _expired;

  int get expiredCalls => _expired.length;

  Future<bool> get(String path) =>
      client.get(path, parse: (d) => (d as Map<String, dynamic>)['ok'] as bool);
}

/// Klien memegang 'access-old' yang SUDAH tidak sah di server, jadi request
/// pertama pasti mendapat 401.
Future<_Harness> _harness({
  AuthTokens? initial = const AuthTokens(
    accessToken: 'access-old',
    refreshToken: 'refresh-1',
  ),
}) async {
  final server = _FakeServer();
  final store = AuthTokenStore(InMemoryTokenStorage(initial));
  await store.load();
  final expired = <int>[];

  final bare = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = server;
  final refresher = TokenRefresher(
    store: store,
    client: ApiClient(bare),
    onSessionExpired: () => expired.add(1),
  );

  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = server;
  dio.interceptors.add(AuthInterceptor(dio: dio, store: store, refresher: refresher));

  return _Harness._(server, store, ApiClient(dio), refresher, expired);
}

void main() {
  test('beberapa request 401 bersamaan hanya memicu SATU refresh', () async {
    final h = await _harness();

    final results = await Future.wait([
      h.get('/api/a'),
      h.get('/api/b'),
      h.get('/api/c'),
      h.get('/api/d'),
      h.get('/api/e'),
    ]);

    expect(results, everyElement(isTrue));
    expect(h.server.refreshCalls, 1);
    expect(h.server.reuseDetections, 0);
    expect(h.store.current?.refreshToken, 'refresh-2');
    expect(h.expiredCalls, 0);
  });

  test('request sesudah refresh langsung memakai token baru tanpa 401', () async {
    final h = await _harness();
    await h.get('/api/a');

    expect(await h.get('/api/b'), isTrue);
    expect(h.server.refreshCalls, 1);
  });

  test('401 yang terlambat tidak memicu refresh kedua', () async {
    final h = await _harness();
    await h.refresher.refreshAfterUnauthorized('access-old');
    expect(h.server.refreshCalls, 1);

    // Request lama yang 401-nya baru datang, masih membawa token sebelum refresh.
    final tokens = await h.refresher.refreshAfterUnauthorized('access-old');

    expect(h.server.refreshCalls, 1);
    expect(tokens?.refreshToken, 'refresh-2');
  });

  test('refresh ditolak 401: sesi berakhir sekali, token dihapus', () async {
    final h = await _harness();
    h.server.refreshMode = _RefreshMode.unauthorized;

    await expectLater(
      Future.wait([h.get('/api/a'), h.get('/api/b')]),
      throwsA(isA<UnauthorizedFailure>()),
    );

    expect(h.server.refreshCalls, 1);
    expect(h.expiredCalls, 1);
    expect(h.store.current, isNull);
  });

  test('refresh gagal karena jaringan: token dipertahankan, tidak diulang', () async {
    final h = await _harness();
    h.server.refreshMode = _RefreshMode.networkError;

    await expectLater(h.get('/api/a'), throwsA(isA<NetworkFailure>()));

    expect(h.server.refreshCalls, 1);
    expect(h.expiredCalls, 0);
    expect(h.store.current?.refreshToken, 'refresh-1');
  });

  test('endpoint publik: tanpa Bearer dan 401 tidak memicu refresh', () async {
    final h = await _harness();

    await expectLater(
      h.client.post(
        '/api/auth/login',
        body: {'email': 'a@b.c', 'password': 'x'},
        parse: (_) => 0,
      ),
      throwsA(isA<UnauthorizedFailure>()),
    );

    expect(h.server.refreshCalls, 0);
    expect(h.server.loginAuthHeaders, [null]);
  });

  test('tanpa sesi: 401 diteruskan tanpa refresh', () async {
    final h = await _harness(initial: null);

    await expectLater(h.get('/api/a'), throwsA(isA<UnauthorizedFailure>()));

    expect(h.server.refreshCalls, 0);
    expect(h.expiredCalls, 0);
  });

  test('logout setelah refresh mengirim refresh token yang BARU', () async {
    final h = await _harness();

    await h.client.send(
      'POST',
      '/api/auth/logout',
      body: {'refreshToken': 'refresh-1'},
    );

    expect(h.server.logoutBodies.last, {'refreshToken': 'refresh-2'});
  });
}
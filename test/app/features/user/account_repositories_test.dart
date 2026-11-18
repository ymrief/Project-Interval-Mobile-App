import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/user/data/user_repository.dart';

import '../../../helpers/in_memory_token_storage.dart';

class _Recorder implements HttpClientAdapter {
  _Recorder(this._respond);

  final ResponseBody Function(RequestOptions options) _respond;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
      RequestOptions options,
      Stream<Uint8List>? requestStream,
      Future<void>? cancelFuture,
      ) async {
    requests.add(options);
    return _respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

const _profile = {
  'id': 'u1',
  'fullName': 'Budi Baru',
  'email': 'budi@example.com',
  'timezone': 'Asia/Makassar',
};

ApiClient _client(_Recorder adapter) =>
    ApiClient(Dio(BaseOptions(baseUrl: 'http://test.local'))..httpClientAdapter = adapter);

void main() {
  group('UserRepository.updateProfile', () {
    test('hanya mengirim field yang diberikan (nama saja)', () async {
      final adapter = _Recorder(
            (_) => _json(200, {'success': true, 'message': 'OK', 'data': _profile}),
      );
      final repo = UserRepository(
        api: _client(adapter),
        store: AuthTokenStore(InMemoryTokenStorage()),
      );

      final user = await repo.updateProfile(fullName: 'Budi Baru');

      expect(adapter.requests.single.method, 'PATCH');
      expect(adapter.requests.single.path, '/api/users/me');
      expect(adapter.requests.single.data, {'fullName': 'Budi Baru'});
      expect(user.fullName, 'Budi Baru');
    });

    test('hanya mengirim timezone bila hanya itu yang berubah', () async {
      final adapter = _Recorder(
            (_) => _json(200, {'success': true, 'message': 'OK', 'data': _profile}),
      );
      final repo = UserRepository(
        api: _client(adapter),
        store: AuthTokenStore(InMemoryTokenStorage()),
      );

      await repo.updateProfile(timezone: 'Asia/Makassar');

      expect(adapter.requests.single.data, {'timezone': 'Asia/Makassar'});
    });
  });

  group('UserRepository.changePassword', () {
    test('menyimpan pasangan token BARU dari respons', () async {
      final adapter = _Recorder(
            (_) => _json(200, {
          'success': true,
          'message': 'OK',
          'data': {
            'accessToken': 'access-baru',
            'tokenType': 'Bearer',
            'expiresIn': 900,
            'refreshToken': 'refresh-baru',
          },
        }),
      );
      final store = AuthTokenStore(
        InMemoryTokenStorage(
          const AuthTokens(accessToken: 'access-lama', refreshToken: 'refresh-lama'),
        ),
      );
      await store.load();
      final repo = UserRepository(api: _client(adapter), store: store);

      await repo.changePassword(currentPassword: 'lama-123', newPassword: 'baru-12345');

      expect(adapter.requests.single.path, '/api/users/me/password');
      expect(adapter.requests.single.data, {
        'currentPassword': 'lama-123',
        'newPassword': 'baru-12345',
      });
      expect(
        store.current,
        const AuthTokens(accessToken: 'access-baru', refreshToken: 'refresh-baru'),
      );
    });

    test('ditolak 422: token lama tidak berubah', () async {
      final adapter = _Recorder(
            (_) => _json(422, {
          'success': false,
          'message': 'Validation failed',
          'errors': {'currentPassword': 'Password does not match'},
        }),
      );
      const original = AuthTokens(accessToken: 'access-lama', refreshToken: 'refresh-lama');
      final store = AuthTokenStore(InMemoryTokenStorage(original));
      await store.load();
      final repo = UserRepository(api: _client(adapter), store: store);

      await expectLater(
        repo.changePassword(currentPassword: 'salah', newPassword: 'baru-12345'),
        throwsA(
          isA<ValidationFailure>().having(
                (f) => f.fieldErrors['currentPassword'],
            'currentPassword',
            isNotNull,
          ),
        ),
      );
      expect(store.current, original);
    });
  });

  test('AuthRepository.logoutAll memanggil POST /api/auth/logout-all tanpa body', () async {
    final adapter = _Recorder(
          (_) => _json(200, {'success': true, 'message': 'OK', 'data': null}),
    );
    final repo = AuthRepository(
      api: _client(adapter),
      store: AuthTokenStore(InMemoryTokenStorage()),
    );

    await repo.logoutAll();

    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/api/auth/logout-all');
    expect(adapter.requests.single.data, isNull);
  });

  test('AuthRepository.logoutAll melempar kegagalan (tidak ditelan)', () async {
    final adapter = _Recorder(
          (options) => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout,
      ),
    );
    final repo = AuthRepository(
      api: _client(adapter),
      store: AuthTokenStore(InMemoryTokenStorage()),
    );

    await expectLater(repo.logoutAll(), throwsA(isA<NetworkFailure>()));
  });
}
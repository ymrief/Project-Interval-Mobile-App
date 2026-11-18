import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';

class AuthRepository {
  AuthRepository({required this._api, required this._store});

  final ApiClient _api;
  final AuthTokenStore _store;

  /// Register tidak mengembalikan token; panggil [login] setelahnya.
  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
    String? timezone,
  }) =>
      _api.post(
        '/api/auth/register',
        body: {
          'fullName': fullName,
          'email': email,
          'password': password,
          'timezone': ?timezone,
        },
        parse: UserProfile.fromJson,
      );

  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final result = await _api.post(
      '/api/auth/login',
      body: {'email': email, 'password': password},
      parse: _LoginResult.fromJson,
    );
    await _store.save(result.tokens);
    return result.user;
  }

  Future<UserProfile> fetchMe() =>
      _api.get('/api/users/me', parse: UserProfile.fromJson);

  /// Tidak pernah melempar: keluar harus selalu berhasil di sisi perangkat,
  /// walau panggilan ke server gagal (mis. tanpa jaringan).
  Future<void> logout() async {
    try {
      final tokens = _store.current;
      if (tokens != null) {
        await _api.send(
          'POST',
          '/api/auth/logout',
          body: {'refreshToken': tokens.refreshToken},
        );
      }
    } on ApiFailure {
      // Best effort. Access token tetap berlaku di server sampai habis (maks 15 menit).
    } finally {
      await _store.clear();
    }
  }

  /// Mencabut semua refresh token pengguna di server. Berbeda dengan [logout],
  /// kegagalan DILEMPAR: kalau server tidak sempat mencabut, perangkat lain
  /// tetap masuk, dan keluar lokal diam-diam memberi rasa aman palsu.
  Future<void> logoutAll() => _api.send('POST', '/api/auth/logout-all');
}

class _LoginResult {
  const _LoginResult(this.tokens, this.user);

  factory _LoginResult.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return _LoginResult(AuthTokens.fromJson(map), UserProfile.fromJson(map['user']));
  }

  final AuthTokens tokens;
  final UserProfile user;
}

final authRepositoryProvider = Provider<AuthRepository>(
      (ref) => AuthRepository(
    api: ref.watch(apiClientProvider),
    store: ref.watch(authTokenStoreProvider),
  ),
);
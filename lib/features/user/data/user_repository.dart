import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';

class UserRepository {
  UserRepository({required this._api, required this._store});

  final ApiClient _api;
  final AuthTokenStore _store;

  /// Semantik PATCH (Bagian 5.1): field yang tidak dikirim tidak diubah, jadi
  /// kirim HANYA yang berubah. Email tidak bisa diubah di sini.
  Future<UserProfile> updateProfile({String? fullName, String? timezone}) =>
      _api.patch(
        '/api/users/me',
        body: {'fullName': ?fullName, 'timezone': ?timezone},
        parse: UserProfile.fromJson,
      );

  /// Server mencabut semua sesi lain dan mengembalikan pasangan token baru yang
  /// menjaga perangkat ini tetap masuk, jadi token baru WAJIB disimpan.
  /// Bila respons hilang di jalan, perangkat ini bisa saja sudah dicabut dan
  /// akan keluar pada refresh berikutnya; itu perilaku yang dapat diterima.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final tokens = await _api.patch(
      '/api/users/me/password',
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
      parse: AuthTokens.fromJson,
    );
    await _store.save(tokens);
  }
}

final userRepositoryProvider = Provider<UserRepository>(
      (ref) => UserRepository(
    api: ref.watch(apiClientProvider),
    store: ref.watch(authTokenStoreProvider),
  ),
);
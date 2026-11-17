import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';

/// Penyimpanan persisten token. Berupa antarmuka agar test bisa memakai versi memori.
abstract interface class TokenStorage {
  Future<AuthTokens?> read();
  Future<void> write(AuthTokens tokens);
  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  // Satu entri JSON (bukan dua kunci) supaya penulisannya atomik: tidak
  // mungkin tersimpan access token baru dengan refresh token lama.
  static const _key = 'auth.tokens';

  @override
  Future<AuthTokens?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      return AuthTokens.fromJson(jsonDecode(raw));
    } on Object catch (e) {
      // Data tidak terbaca (mis. kunci Keystore hilang setelah restore/backup)
      // atau formatnya rusak: anggap tidak ada sesi dan bersihkan sisanya.
      debugPrint('Token tersimpan tidak terbaca, dibersihkan: $e');
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(AuthTokens tokens) => _storage.write(
    key: _key,
    value: jsonEncode({
      'accessToken': tokens.accessToken,
      'refreshToken': tokens.refreshToken,
    }),
  );

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Object catch (e) {
      debugPrint('Gagal menghapus token: $e');
    }
  }
}

/// Token sesi saat ini: salinan di memori (dibaca sinkron oleh interceptor)
/// ditambah persistensi. Pembacaan sinkron penting: pemeriksaan "apakah refresh
/// sedang berjalan" dan "token sudah berganti" tidak boleh disela `await`.
class AuthTokenStore {
  AuthTokenStore(this._storage);

  final TokenStorage _storage;
  AuthTokens? _current;

  AuthTokens? get current => _current;

  Future<void> load() async => _current = await _storage.read();

  Future<void> save(AuthTokens tokens) async {
    _current = tokens; // memori dulu: request berikutnya langsung memakai token baru
    try {
      await _storage.write(tokens);
    } on Object catch (e) {
      // Sesi tetap berjalan di memori. Risikonya: setelah aplikasi dimulai ulang
      // refresh token lama (sudah diputar) dipakai dan sesi berakhir.
      debugPrint('Gagal menyimpan token: $e');
    }
  }

  Future<void> clear() async {
    _current = null;
    await _storage.clear();
  }
}

final authTokenStoreProvider = Provider<AuthTokenStore>(
      (ref) => AuthTokenStore(SecureTokenStorage()),
);
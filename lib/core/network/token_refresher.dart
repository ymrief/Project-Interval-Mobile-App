import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';

/// Refresh token *single-flight* (Bagian 6.1 dokumen): setiap refresh memutar
/// refresh token, dan memakai token lama dua kali dianggap pencurian sehingga
/// backend mencabut semua sesi. Karena itu hanya boleh ada SATU refresh berjalan.
///
/// [client] harus memakai Dio TANPA interceptor auth, agar refresh yang gagal
/// tidak memicu refresh lagi.
class TokenRefresher {
  TokenRefresher({
    required this._store,
    required this._client,
    required this._onSessionExpired,
  });

  final AuthTokenStore _store;
  final ApiClient _client;
  final void Function() _onSessionExpired;

  Future<AuthTokens?>? _inFlight;

  /// Refresh yang sedang berjalan (jika ada), agar request baru bisa menunggu.
  Future<AuthTokens?>? get inFlight => _inFlight;

  /// Dipanggil saat sebuah request menerima 401. [usedAccessToken] adalah access
  /// token yang dipakai request itu. Hasil null berarti tidak ada sesi.
  /// Melempar [UnauthorizedFailure] kalau sesi berakhir, atau [ApiFailure] lain
  /// kalau refresh gagal tanpa membuktikan token tidak sah (jaringan, 5xx).
  Future<AuthTokens?> refreshAfterUnauthorized(String? usedAccessToken) {
    // Urutan pemeriksaan ini sinkron semua (tanpa await) sehingga tidak ada
    // celah bagi dua pemanggil untuk sama-sama memulai refresh.
    final pending = _inFlight;
    if (pending != null) return pending;

    final current = _store.current;
    if (current == null) return Future.value(null);

    // 401 terlambat: request ini memakai token yang sudah diganti oleh refresh
    // lain yang selesai lebih dulu. Cukup ulangi dengan token sekarang.
    if (usedAccessToken != null && usedAccessToken != current.accessToken) {
      return Future.value(current);
    }

    final future = _refresh(current).whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }

  Future<AuthTokens?> _refresh(AuthTokens current) async {
    try {
      final fresh = await _client.post(
        '/api/auth/refresh',
        body: {'refreshToken': current.refreshToken},
        parse: AuthTokens.fromJson,
      );
      await _store.save(fresh); // simpan refresh token baru segera
      return fresh;
    } on UnauthorizedFailure {
      // Hanya 401 yang membuktikan refresh token tidak sah. Kegagalan jaringan
      // sengaja TIDAK menghapus token dan TIDAK diulang otomatis: respons
      // sebelumnya mungkin sudah sampai dan token lama sudah diputar (6.1 butir 4).
      await _store.clear();
      _onSessionExpired();
      rethrow;
    }
  }
}
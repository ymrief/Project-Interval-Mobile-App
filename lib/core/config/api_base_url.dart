import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:interval_app/core/config/env.dart';

abstract interface class ApiBaseUrlStore {
  Future<String?> read();
  Future<void> write(String url);
  Future<void> clear();
}

class SecureApiBaseUrlStore implements ApiBaseUrlStore {
  SecureApiBaseUrlStore([FlutterSecureStorage? storage])
      : _storage = storage ?? FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'dev.apiBaseUrl';

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(String url) => _storage.write(key: _key, value: url);

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Object catch (e) {
      debugPrint('Gagal menghapus alamat server: $e');
    }
  }
}

/// Merapikan isian pengguna menjadi `skema://host[:port]`, atau null bila tidak
/// sah. Skema bawaan `http` (jaringan lokal), path dan query dibuang, port dipertahankan.
String? normalizeBaseUrl(String raw) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  if (!text.contains('://')) text = 'http://$text';
  final uri = Uri.tryParse(text);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return null;
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
  ).toString();
}

final apiBaseUrlStoreProvider = Provider<ApiBaseUrlStore>(
      (ref) => SecureApiBaseUrlStore(),
);

/// Alamat tersimpan yang dibaca bootstrap SEBELUM runApp. Null di flavor prod
/// (nilai tersimpan tidak pernah dibaca di sana) dan di test.
final savedApiBaseUrlProvider = Provider<String?>((ref) => null);

/// Alamat backend yang dipakai seluruh aplikasi. Hanya flavor dev yang boleh
/// mengubahnya; prod selalu memakai alamat dari [Env].
class ApiBaseUrlController extends Notifier<String> {
  @override
  String build() =>
      ref.watch(savedApiBaseUrlProvider) ?? ref.watch(envProvider).baseUrl;

  bool get canChange => ref.read(envProvider).isDev;

  /// Mengembalikan false bila alamat tidak sah atau flavor ini bukan dev.
  /// Dio dibangun ulang otomatis karena provider-nya memantau nilai ini.
  Future<bool> save(String raw) async {
    final url = normalizeBaseUrl(raw);
    if (url == null || !canChange) return false;
    await ref.read(apiBaseUrlStoreProvider).write(url);
    if (ref.mounted) state = url;
    return true;
  }

  Future<void> reset() async {
    if (!canChange) return;
    await ref.read(apiBaseUrlStoreProvider).clear();
    if (ref.mounted) state = ref.read(envProvider).baseUrl;
  }
}

final apiBaseUrlProvider = NotifierProvider<ApiBaseUrlController, String>(
  ApiBaseUrlController.new,
);
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';

/// Id perangkat dari `POST /api/devices`. Tidak ada endpoint daftar perangkat,
/// jadi id ini HANYA tersedia di klien dan satu-satunya cara untuk `DELETE`.
abstract interface class DeviceIdStorage {
  Future<String?> read();
  Future<void> write(String id);
  Future<void> clear();
}

class SecureDeviceIdStorage implements DeviceIdStorage {
  SecureDeviceIdStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'notifications.deviceId';

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on Object {
      return null; // tidak terbaca = anggap belum terdaftar
    }
  }

  @override
  Future<void> write(String id) => _storage.write(key: _key, value: id);

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Object catch (e) {
      debugPrint('Gagal menghapus id perangkat: $e');
    }
  }
}

/// Mendaftarkan token FCM perangkat ini ke backend dan mencabutnya saat logout.
/// Semuanya best effort: kegagalan tidak boleh mengganggu login atau logout.
class DeviceRegistration {
  DeviceRegistration({
    required this._api,
    required this._push,
    required this._storage,
  });

  final ApiClient _api;
  final PushMessaging _push;
  final DeviceIdStorage _storage;

  /// Upsert berdasarkan token (Bagian 5.8): aman diulang. Dipanggil setiap
  /// sesi dimulai (login atau pemulihan sesi) dan saat token berganti. Juga
  /// mengaktifkan kembali perangkat yang dinonaktifkan backend (UNREGISTERED).
  Future<void> sync() async {
    try {
      final token = await _push.getToken();
      if (token == null) return;
      final id = await _api.post(
        '/api/devices',
        body: {
          'fcmToken': token,
          'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID',
        },
        parse: (data) => (data as Map<String, dynamic>)['id'] as String,
      );
      await _storage.write(id);
    } on ApiFailure catch (failure) {
      debugPrint('Pendaftaran perangkat gagal, dicoba lagi nanti: $failure');
    } on Object catch (e) {
      debugPrint('Token FCM tidak tersedia: $e');
    }
  }

  /// `DELETE /api/devices/{id}`. HARUS dipanggil sebelum token sesi dihapus
  /// (butuh Bearer). Id lokal selalu dihapus walau panggilannya gagal; token
  /// lama yang tersisa dinonaktifkan backend sendiri saat FCM menjawab UNREGISTERED.
  Future<void> unregister() async {
    final id = await _storage.read();
    if (id == null) return;
    try {
      await _api.send('DELETE', '/api/devices/$id');
    } on ApiFailure catch (failure) {
      // 404 (sudah hilang atau milik pengguna lain) dan jaringan sama-sama diabaikan.
      debugPrint('Pencabutan perangkat gagal: $failure');
    } finally {
      await _storage.clear();
    }
  }
}

final deviceIdStorageProvider = Provider<DeviceIdStorage>(
      (ref) => SecureDeviceIdStorage(),
);

final deviceRegistrationProvider = Provider<DeviceRegistration>(
      (ref) => DeviceRegistration(
    api: ref.watch(apiClientProvider),
    push: ref.watch(pushMessagingProvider),
    storage: ref.watch(deviceIdStorageProvider),
  ),
);
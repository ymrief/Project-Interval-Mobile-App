import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pesan push yang sudah disederhanakan, lepas dari tipe Firebase.
class PushMessage {
  const PushMessage({this.title, this.body, this.data = const {}});

  final String? title;
  final String? body;

  /// Semua nilai bertipe String (Bagian 7.2): `type`, `medicationLogId`,
  /// `scheduledAt` (UTC), `sound`.
  final Map<String, String> data;

  /// Id log untuk membuka layar dosis; null bila tidak ada atau kosong.
  String? get medicationLogId {
    final id = data['medicationLogId'];
    return (id == null || id.isEmpty) ? null : id;
  }

  /// Backend mengirim `sound: "false"` bila pengguna mematikan suara.
  bool get soundEnabled => data['sound'] != 'false';
}

enum PushPermission {
  granted,
  denied,
  notDetermined,

  /// Firebase tidak aktif di build ini.
  unavailable,
}

/// Pembungkus FCM agar logika koordinasi teruji tanpa Firebase.
abstract interface class PushMessaging {
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;

  /// Pesan yang tiba saat aplikasi di FOREGROUND (sistem tidak menampilkannya).
  Stream<PushMessage> get onMessage;

  /// Notifikasi diketuk saat aplikasi di BACKGROUND.
  Stream<PushMessage> get onMessageOpenedApp;

  /// Notifikasi yang diketuk saat aplikasi TERMINATED dan memulai aplikasi.
  Future<PushMessage?> getInitialMessage();

  Future<PushPermission> permission();
  Future<PushPermission> requestPermission();
}

/// Bawaan bila Firebase tidak dikonfigurasi (dan di test): semuanya kosong.
class DisabledPushMessaging implements PushMessaging {
  const DisabledPushMessaging();

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream<String>.empty();

  @override
  Stream<PushMessage> get onMessage => const Stream<PushMessage>.empty();

  @override
  Stream<PushMessage> get onMessageOpenedApp => const Stream<PushMessage>.empty();

  @override
  Future<PushMessage?> getInitialMessage() async => null;

  @override
  Future<PushPermission> permission() async => PushPermission.unavailable;

  @override
  Future<PushPermission> requestPermission() async => PushPermission.unavailable;
}

/// Diganti dengan implementasi Firebase di bootstrap bila Firebase berhasil diinisialisasi.
final pushMessagingProvider = Provider<PushMessaging>(
      (ref) => const DisabledPushMessaging(),
);

/// Status izin notifikasi sistem. Di-invalidate saat aplikasi kembali ke
/// foreground, karena pengguna bisa mengubahnya di pengaturan sistem.
final notificationPermissionProvider = FutureProvider.autoDispose<PushPermission>(
      (ref) => ref.watch(pushMessagingProvider).permission(),
);
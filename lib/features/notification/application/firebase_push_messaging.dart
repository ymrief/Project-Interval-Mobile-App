import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';

class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  PushMessage _toPush(RemoteMessage message) => PushMessage(
    title: message.notification?.title,
    body: message.notification?.body,
    // Backend mengirim semua nilai data sebagai String; paksa agar aman.
    data: {for (final e in message.data.entries) e.key: '${e.value}'},
  );

  PushPermission _toPermission(AuthorizationStatus status) => switch (status) {
    AuthorizationStatus.authorized || AuthorizationStatus.provisional =>
    PushPermission.granted,
    AuthorizationStatus.denied ||
    AuthorizationStatus.deniedPermanently => PushPermission.denied,
    AuthorizationStatus.notDetermined => PushPermission.notDetermined,
  };

  @override
  // ignore: deprecated_member_use
  Future<String?> getToken() => _messaging.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get onMessage => FirebaseMessaging.onMessage.map(_toPush);

  @override
  Stream<PushMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(_toPush);

  @override
  Future<PushMessage?> getInitialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _toPush(message);
  }

  @override
  Future<PushPermission> permission() async =>
      _toPermission((await _messaging.getNotificationSettings()).authorizationStatus);

  /// Di Android 13+ ini memunculkan dialog izin sistem. Setelah ditolak dua
  /// kali, Android tidak menampilkan dialog lagi; pengguna harus ke Pengaturan.
  @override
  Future<PushPermission> requestPermission() async =>
      _toPermission((await _messaging.requestPermission()).authorizationStatus);
}
import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:interval_app/features/notification/application/local_notifier.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';

class FlutterLocalNotifier implements LocalNotifier {
  FlutterLocalNotifier();

  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();

  @override
  Stream<String> get onTap => _taps.stream;

  @override
  Future<void> init() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_notification'),
      ),
      // Hanya berjalan saat aplikasi hidup; start dari notifikasi lewat launchPayload().
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) _taps.add(payload);
      },
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    // Suara ditentukan channel di Android 8+, jadi dua channel (bersuara dan senyap).
    // `reminders` juga channel bawaan notifikasi FCM yang ditampilkan sistem.
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        remindersChannelId,
        'Pengingat obat',
        description: 'Pengingat saat waktunya minum obat',
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        remindersSilentChannelId,
        'Pengingat obat (tanpa suara)',
        description: 'Pengingat saat waktunya minum obat, tanpa suara',
        importance: Importance.high,
        playSound: false,
      ),
    );
  }

  @override
  Future<void> show(PushMessage message) {
    final silent = !message.soundEnabled;
    final logId = message.medicationLogId;
    return _plugin.show(
      // Id dari log: pengingat dini dan pengingat tepat waktu untuk dosis yang
      // sama saling menggantikan, bukan menumpuk.
      id: (logId ?? message.title ?? '').hashCode & 0x7fffffff,
      title: message.title,
      body: message.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelIdFor(message),
          silent ? 'Pengingat obat (tanpa suara)' : 'Pengingat obat',
          importance: Importance.high,
          priority: Priority.high,
          playSound: !silent,
        ),
      ),
      payload: logId,
    );
  }

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      return details?.notificationResponse?.payload;
    }
    return null;
  }
}
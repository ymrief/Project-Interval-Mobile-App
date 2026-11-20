import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';

const remindersChannelId = 'reminders';
const remindersSilentChannelId = 'reminders_silent';

/// Channel untuk notifikasi foreground. Suara di Android 8+ ditentukan oleh
/// channel, bukan per notifikasi, jadi ada dua channel dan `data.sound` memilih.
String channelIdFor(PushMessage message) =>
    message.soundEnabled ? remindersChannelId : remindersSilentChannelId;

/// Pembungkus notifikasi lokal. Dipakai untuk menampilkan pesan FCM yang tiba
/// saat aplikasi di foreground.
abstract interface class LocalNotifier {
  Future<void> init();
  Future<void> show(PushMessage message);

  /// Notifikasi lokal diketuk; isinya `medicationLogId`.
  Stream<String> get onTap;

  /// Payload bila aplikasi dimulai dari notifikasi lokal.
  Future<String?> launchPayload();
}

class DisabledLocalNotifier implements LocalNotifier {
  const DisabledLocalNotifier();

  @override
  Future<void> init() async {}

  @override
  Future<void> show(PushMessage message) async {}

  @override
  Stream<String> get onTap => const Stream<String>.empty();

  @override
  Future<String?> launchPayload() async => null;
}

final localNotifierProvider = Provider<LocalNotifier>(
      (ref) => const DisabledLocalNotifier(),
);
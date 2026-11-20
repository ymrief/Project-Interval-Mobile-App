import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/features/notification/application/local_notifier.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';
import 'package:interval_app/features/notification/domain/notification_models.dart';

void main() {
  test('NotificationPreferences.fromJson', () {
    final prefs = NotificationPreferences.fromJson({
      'notificationsEnabled': true,
      'soundEnabled': false,
      'reminderBeforeMinutes': 15,
    });

    expect(prefs.notificationsEnabled, isTrue);
    expect(prefs.soundEnabled, isFalse);
    expect(prefs.reminderBeforeMinutes, 15);
    expect(prefs.copyWith(soundEnabled: true).soundEnabled, isTrue);
    expect(prefs.copyWith(soundEnabled: true).reminderBeforeMinutes, 15);
  });

  group('NotificationHistoryItem.fromJson', () {
    test('membaca semua field dan waktu sebagai instan UTC', () {
      final item = NotificationHistoryItem.fromJson({
        'id': 'n1',
        'medicationLogId': 'l1',
        'notificationType': 'PRE_REMINDER',
        'deliveryStatus': 'SENT',
        'sentAt': '2026-11-12T20:00:02+07:00',
        'errorMessage': null,
        'createdAt': '2026-11-12T20:00:01+07:00',
      });

      expect(item.type, NotificationType.preReminder);
      expect(item.deliveryStatus, DeliveryStatus.sent);
      expect(item.sentAt, DateTime.utc(2026, 11, 12, 13, 0, 2));
      expect(item.medicationLogId, 'l1');
    });

    test('sentAt dan medicationLogId boleh null', () {
      final item = NotificationHistoryItem.fromJson({
        'id': 'n2',
        'medicationLogId': null,
        'notificationType': 'MEDICATION_REMINDER',
        'deliveryStatus': 'FAILED',
        'sentAt': null,
        'errorMessage': 'Requested entity was not found',
        'createdAt': '2026-11-12T20:00:01+07:00',
      });

      expect(item.sentAt, isNull);
      expect(item.medicationLogId, isNull);
      expect(item.errorMessage, isNotNull);
    });

    test('tipe baru dari backend jatuh ke unknown', () {
      expect(NotificationType.fromApi('SESUATU_BARU'), NotificationType.unknown);
      expect(NotificationType.fromApi(null), NotificationType.unknown);
    });
  });

  group('PushMessage', () {
    test('medicationLogId kosong dianggap tidak ada', () {
      expect(const PushMessage(data: {'medicationLogId': ''}).medicationLogId, isNull);
      expect(const PushMessage().medicationLogId, isNull);
      expect(const PushMessage(data: {'medicationLogId': 'x'}).medicationLogId, 'x');
    });

    test('sound: hanya "false" yang membisukan', () {
      expect(const PushMessage(data: {'sound': 'false'}).soundEnabled, isFalse);
      expect(const PushMessage(data: {'sound': 'true'}).soundEnabled, isTrue);
      expect(const PushMessage().soundEnabled, isTrue);
    });

    test('channel foreground mengikuti data.sound', () {
      expect(
        channelIdFor(const PushMessage(data: {'sound': 'false'})),
        remindersSilentChannelId,
      );
      expect(
        channelIdFor(const PushMessage(data: {'sound': 'true'})),
        remindersChannelId,
      );
    });
  });
}
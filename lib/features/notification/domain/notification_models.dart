enum NotificationType {
  medicationReminder('MEDICATION_REMINDER'),
  preReminder('PRE_REMINDER'),
  missedAlert('MISSED_ALERT'),
  unknown('');

  const NotificationType(this.apiValue);

  final String apiValue;

  /// Tipe baru dari backend jatuh ke [unknown], ditampilkan sebagai "Notifikasi".
  static NotificationType fromApi(String? value) => values.firstWhere(
        (t) => t != unknown && t.apiValue == value,
    orElse: () => unknown,
  );
}

enum DeliveryStatus {
  queued('QUEUED'),
  sent('SENT'),
  failed('FAILED');

  const DeliveryStatus(this.apiValue);

  final String apiValue;

  static DeliveryStatus fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => queued);
}

/// `GET/PATCH /api/notification-preferences`.
class NotificationPreferences {
  const NotificationPreferences({
    required this.notificationsEnabled,
    required this.soundEnabled,
    required this.reminderBeforeMinutes,
  });

  factory NotificationPreferences.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return NotificationPreferences(
      notificationsEnabled: map['notificationsEnabled'] as bool,
      soundEnabled: map['soundEnabled'] as bool,
      reminderBeforeMinutes: (map['reminderBeforeMinutes'] as num).toInt(),
    );
  }

  final bool notificationsEnabled;
  final bool soundEnabled;

  /// 0 = hanya tepat waktu; N > 0 menambah satu pengingat dini N menit sebelumnya (0-1440).
  final int reminderBeforeMinutes;

  NotificationPreferences copyWith({
    bool? notificationsEnabled,
    bool? soundEnabled,
    int? reminderBeforeMinutes,
  }) =>
      NotificationPreferences(
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        soundEnabled: soundEnabled ?? this.soundEnabled,
        reminderBeforeMinutes: reminderBeforeMinutes ?? this.reminderBeforeMinutes,
      );

  @override
  bool operator ==(Object other) =>
      other is NotificationPreferences &&
          other.notificationsEnabled == notificationsEnabled &&
          other.soundEnabled == soundEnabled &&
          other.reminderBeforeMinutes == reminderBeforeMinutes;

  @override
  int get hashCode =>
      Object.hash(notificationsEnabled, soundEnabled, reminderBeforeMinutes);
}

/// Satu baris `GET /api/notifications/history`.
class NotificationHistoryItem {
  const NotificationHistoryItem({
    required this.id,
    this.medicationLogId,
    required this.type,
    required this.deliveryStatus,
    this.sentAt,
    this.errorMessage,
    required this.createdAt,
  });

  factory NotificationHistoryItem.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    final sentAt = map['sentAt'] as String?;
    return NotificationHistoryItem(
      id: map['id'] as String,
      medicationLogId: map['medicationLogId'] as String?,
      type: NotificationType.fromApi(map['notificationType'] as String?),
      deliveryStatus: DeliveryStatus.fromApi(map['deliveryStatus'] as String?),
      // Instan UTC; tampilkan lewat inZone(...) di zona profil.
      sentAt: sentAt == null ? null : DateTime.parse(sentAt),
      errorMessage: map['errorMessage'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  final String id;

  /// Null bila dosisnya sudah dihapus permanen: tidak ada layar tujuan.
  final String? medicationLogId;
  final NotificationType type;
  final DeliveryStatus deliveryStatus;
  final DateTime? sentAt;
  final String? errorMessage;
  final DateTime createdAt;
}
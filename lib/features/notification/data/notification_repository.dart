import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/features/notification/domain/notification_models.dart';

class NotificationRepository {
  NotificationRepository({required this._api});

  final ApiClient _api;

  Future<NotificationPreferences> getPreferences() => _api.get(
    '/api/notification-preferences',
    parse: NotificationPreferences.fromJson,
  );

  /// PATCH parsial: field yang tidak diberikan tidak dikirim. `reminderBeforeMinutes`
  /// harus 0-1440 (422 bila di luar).
  Future<NotificationPreferences> updatePreferences({
    bool? notificationsEnabled,
    bool? soundEnabled,
    int? reminderBeforeMinutes,
  }) =>
      _api.patch(
        '/api/notification-preferences',
        body: {
          'notificationsEnabled': ?notificationsEnabled,
          'soundEnabled': ?soundEnabled,
          'reminderBeforeMinutes': ?reminderBeforeMinutes,
        },
        parse: NotificationPreferences.fromJson,
      );

  Future<PageResponse<NotificationHistoryItem>> history({
    required int page,
    required int size,
    DeliveryStatus? deliveryStatus,
  }) =>
      _api.get(
        '/api/notifications/history',
        query: {
          'page': page,
          'size': size,
          'deliveryStatus': deliveryStatus?.apiValue,
        },
        parse: (data) => PageResponse.fromJson(data, NotificationHistoryItem.fromJson),
      );
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
      (ref) => NotificationRepository(api: ref.watch(apiClientProvider)),
);
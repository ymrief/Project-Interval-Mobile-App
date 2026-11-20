import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/features/notification/data/notification_repository.dart';
import 'package:interval_app/features/notification/domain/notification_models.dart';

class _Recorder implements HttpClientAdapter {
  _Recorder(this._respond);

  final ResponseBody Function(RequestOptions options) _respond;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
      RequestOptions options,
      Stream<Uint8List>? requestStream,
      Future<void>? cancelFuture,
      ) async {
    requests.add(options);
    return _respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

const _prefsJson = {
  'notificationsEnabled': true,
  'soundEnabled': true,
  'reminderBeforeMinutes': 0,
};

NotificationRepository _repo(_Recorder adapter) => NotificationRepository(
  api: ApiClient(
    Dio(BaseOptions(baseUrl: 'http://test.local'))..httpClientAdapter = adapter,
  ),
);

_Recorder _ok(Object? data) =>
    _Recorder((_) => _json(200, {'success': true, 'message': 'OK', 'data': data}));

void main() {
  test('getPreferences', () async {
    final adapter = _ok(_prefsJson);

    final prefs = await _repo(adapter).getPreferences();

    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.path, '/api/notification-preferences');
    expect(prefs.soundEnabled, isTrue);
  });

  group('updatePreferences (PATCH parsial)', () {
    test('hanya mengirim field yang diberikan', () async {
      final adapter = _ok(_prefsJson);

      await _repo(adapter).updatePreferences(soundEnabled: false);

      expect(adapter.requests.single.method, 'PATCH');
      expect(adapter.requests.single.data, {'soundEnabled': false});
    });

    test('reminderBeforeMinutes 0 tetap dikirim (0 bukan "tidak ada")', () async {
      final adapter = _ok(_prefsJson);

      await _repo(adapter).updatePreferences(reminderBeforeMinutes: 0);

      expect(adapter.requests.single.data, {'reminderBeforeMinutes': 0});
    });

    test('beberapa field sekaligus', () async {
      final adapter = _ok(_prefsJson);

      await _repo(adapter).updatePreferences(
        notificationsEnabled: false,
        reminderBeforeMinutes: 10,
      );

      expect(adapter.requests.single.data, {
        'notificationsEnabled': false,
        'reminderBeforeMinutes': 10,
      });
    });
  });

  group('history', () {
    final pageJson = {
      'items': [
        {
          'id': 'n1',
          'medicationLogId': 'l1',
          'notificationType': 'MEDICATION_REMINDER',
          'deliveryStatus': 'SENT',
          'sentAt': '2026-11-12T20:00:02+07:00',
          'errorMessage': null,
          'createdAt': '2026-11-12T20:00:01+07:00',
        },
      ],
      'page': 0,
      'size': 20,
      'totalItems': 1,
      'totalPages': 1,
    };

    test('tanpa filter: deliveryStatus tidak dikirim', () async {
      final adapter = _ok(pageJson);

      final page = await _repo(adapter).history(page: 0, size: 20);

      expect(adapter.requests.single.path, '/api/notifications/history');
      expect(adapter.requests.single.uri.queryParameters, {'page': '0', 'size': '20'});
      expect(page.items.single.deliveryStatus, DeliveryStatus.sent);
    });

    test('filter dikirim sebagai nilai enum HURUF BESAR', () async {
      final adapter = _ok(pageJson);

      await _repo(adapter).history(page: 1, size: 20, deliveryStatus: DeliveryStatus.failed);

      expect(adapter.requests.single.uri.queryParameters, {
        'page': '1',
        'size': '20',
        'deliveryStatus': 'FAILED',
      });
    });
  });
}
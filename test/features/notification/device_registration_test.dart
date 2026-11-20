import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/features/notification/application/device_registration.dart';

import '../../helpers/fake_push.dart';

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

class _MemoryDeviceIdStorage implements DeviceIdStorage {
  String? id;

  @override
  Future<String?> read() async => id;

  @override
  Future<void> write(String id) async => this.id = id;

  @override
  Future<void> clear() async => id = null;
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

DeviceRegistration _registration(
    _Recorder adapter,
    FakePushMessaging push,
    _MemoryDeviceIdStorage storage,
    ) =>
    DeviceRegistration(
      api: ApiClient(
        Dio(BaseOptions(baseUrl: 'http://test.local'))..httpClientAdapter = adapter,
      ),
      push: push,
      storage: storage,
    );

ResponseBody _registered(int status) => _json(status, {
  'success': true,
  'message': 'Device registered successfully',
  'data': {'id': 'dev-1', 'platform': 'ANDROID', 'deviceName': null, 'isActive': true},
});

void main() {
  late FakePushMessaging push;
  late _MemoryDeviceIdStorage storage;

  setUp(() {
    push = FakePushMessaging();
    storage = _MemoryDeviceIdStorage();
  });

  group('sync', () {
    test('mengirim token dan platform, lalu menyimpan id yang dikembalikan', () async {
      final adapter = _Recorder((_) => _registered(201));

      await _registration(adapter, push, storage).sync();

      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.path, '/api/devices');
      expect(adapter.requests.single.data, {'fcmToken': 'token-1', 'platform': 'ANDROID'});
      expect(storage.id, 'dev-1');
    });

    test('token yang sudah ada (200) juga menyimpan id', () async {
      final adapter = _Recorder((_) => _registered(200));

      await _registration(adapter, push, storage).sync();

      expect(storage.id, 'dev-1');
    });

    test('tanpa token FCM: tidak memanggil server', () async {
      push.token = null;
      final adapter = _Recorder((_) => _registered(201));

      await _registration(adapter, push, storage).sync();

      expect(adapter.requests, isEmpty);
      expect(storage.id, isNull);
    });

    test('server menolak atau jaringan putus: tidak melempar dan id lama dipertahankan', () async {
      storage.id = 'lama';
      final adapter = _Recorder(
            (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
        ),
      );

      await expectLater(_registration(adapter, push, storage).sync(), completes);

      expect(storage.id, 'lama');
    });
  });

  group('unregister', () {
    test('DELETE id yang tersimpan lalu menghapusnya', () async {
      storage.id = 'dev-1';
      final adapter = _Recorder((_) => ResponseBody.fromString('', 204));

      await _registration(adapter, push, storage).unregister();

      expect(adapter.requests.single.method, 'DELETE');
      expect(adapter.requests.single.path, '/api/devices/dev-1');
      expect(storage.id, isNull);
    });

    test('tanpa id tersimpan: tidak memanggil server', () async {
      final adapter = _Recorder((_) => ResponseBody.fromString('', 204));

      await _registration(adapter, push, storage).unregister();

      expect(adapter.requests, isEmpty);
    });

    test('gagal (404 atau jaringan): tidak melempar dan id lokal tetap dihapus', () async {
      storage.id = 'dev-1';
      final adapter = _Recorder(
            (_) => _json(404, {'success': false, 'message': 'Device not found', 'errors': null}),
      );

      await expectLater(_registration(adapter, push, storage).unregister(), completes);

      expect(storage.id, isNull);
    });
  });
}
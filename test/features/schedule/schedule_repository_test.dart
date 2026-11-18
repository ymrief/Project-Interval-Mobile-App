import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/schedule/data/schedule_repository.dart';
import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/domain/schedule_input.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';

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

const _scheduleJson = {
  'id': 's1',
  'medicationId': 'm1',
  'frequencyType': 'DAILY',
  'intervalDays': null,
  'doseQuantity': 1.00,
  'doseUnit': 'TABLET',
  'startDate': '2026-11-11',
  'endDate': null,
  'isActive': true,
  'times': [
    {'id': 't1', 'scheduledTime': '08:00:00', 'dayOfWeek': null},
  ],
};

ApiClient _client(_Recorder adapter) => ApiClient(
  Dio(BaseOptions(baseUrl: 'http://test.local'))..httpClientAdapter = adapter,
);

_Recorder _ok(Object? data) =>
    _Recorder((_) => _json(200, {'success': true, 'message': 'OK', 'data': data}));

void main() {
  group('ScheduleRepository', () {
    test('listForMedication: array biasa dengan filter medicationId', () async {
      final adapter = _ok([_scheduleJson]);

      final list = await ScheduleRepository(api: _client(adapter)).listForMedication('m1');

      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.path, '/api/schedules');
      expect(adapter.requests.single.uri.queryParameters, {'medicationId': 'm1'});
      expect(list.single.id, 's1');
    });

    test('create: POST ke jadwal milik obat dengan body lengkap', () async {
      final adapter = _ok(_scheduleJson);
      final repo = ScheduleRepository(api: _client(adapter));

      await repo.create(
        'm1',
        NewSchedule(
          frequencyType: FrequencyType.daily,
          doseQuantity: 1,
          doseUnit: DoseUnit.tablet,
          startDate: DateTime.utc(2026, 11, 11),
          times: const [ScheduleTime(time: ClockTime(8, 0))],
        ),
      );

      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.path, '/api/medications/m1/schedules');
      expect(adapter.requests.single.data, {
        'frequencyType': 'DAILY',
        'doseQuantity': 1.0,
        'doseUnit': 'TABLET',
        'startDate': '2026-11-11',
        'times': [
          {'scheduledTime': '08:00:00'},
        ],
      });
    });

    test('update: hanya mengirim field patch, termasuk null eksplisit', () async {
      final adapter = _ok(_scheduleJson);
      final repo = ScheduleRepository(api: _client(adapter));

      await repo.update('s1', SchedulePatch(endDate: const Clear(), doseQuantity: 2));

      expect(adapter.requests.single.method, 'PATCH');
      expect(adapter.requests.single.path, '/api/schedules/s1');
      final body = adapter.requests.single.data as Map;
      expect(body.containsKey('endDate'), isTrue);
      expect(body['endDate'], isNull);
      expect(body['doseQuantity'], 2.0);
      expect(body.containsKey('times'), isFalse);
    });

    test('setActive hanya mengirim isActive', () async {
      final adapter = _ok(_scheduleJson);

      await ScheduleRepository(api: _client(adapter)).setActive('s1', isActive: false);

      expect(adapter.requests.single.data, {'isActive': false});
    });

    test('delete: DELETE dan menerima 204', () async {
      final adapter = _Recorder((_) => ResponseBody.fromString('', 204));

      await ScheduleRepository(api: _client(adapter)).delete('s1');

      expect(adapter.requests.single.method, 'DELETE');
      expect(adapter.requests.single.path, '/api/schedules/s1');
    });
  });

  group('DashboardRepository.today', () {
    test('membaca array dosis dengan waktu dan status', () async {
      final adapter = _ok([
        {
          'logId': 'l1',
          'medicationId': 'm1',
          'medicationName': 'Paracetamol',
          'dosage': '500 mg',
          'doseQuantity': 1.00,
          'doseUnit': 'TABLET',
          'scheduledAt': '2026-11-12T20:00:00+07:00',
          'status': 'PENDING',
          'actionAt': null,
          'instructions': 'Diminum setelah makan',
        },
      ]);

      final doses = await DashboardRepository(api: _client(adapter)).today();

      expect(adapter.requests.single.path, '/api/dashboard/today');
      expect(doses.single.medicationName, 'Paracetamol');
      expect(doses.single.status, LogStatus.pending);
      expect(doses.single.scheduledAt, DateTime.utc(2026, 11, 12, 13));
      expect(doses.single.actionAt, isNull);
    });
  });
}
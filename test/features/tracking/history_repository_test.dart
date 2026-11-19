import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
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

const _logJson = {
  'id': 'l1',
  'medicationId': 'm1',
  'medicationName': 'Paracetamol',
  'scheduleId': 's1',
  'scheduleTimeId': 't1',
  'doseQuantity': 1.00,
  'doseUnit': 'TABLET',
  'scheduledAt': '2026-11-12T20:00:00+07:00',
  'status': 'TAKEN',
  'actionAt': '2026-11-12T20:05:00+07:00',
  'notes': 'Sudah makan',
};

_Recorder _ok(Object? data) =>
    _Recorder((_) => _json(200, {'success': true, 'message': 'OK', 'data': data}));

TrackingRepository _repo(_Recorder adapter) => TrackingRepository(
  api: ApiClient(
    Dio(BaseOptions(baseUrl: 'http://test.local'))..httpClientAdapter = adapter,
  ),
);

void main() {
  final range = DateRange(DateTime.utc(2026, 10, 14), DateTime.utc(2026, 11, 12));

  group('list', () {
    final pageJson = {
      'items': [_logJson],
      'page': 0,
      'size': 20,
      'totalItems': 1,
      'totalPages': 1,
    };

    test('selalu mengirim from dan to eksplisit; filter kosong tidak dikirim', () async {
      final adapter = _ok(pageJson);

      final page = await _repo(adapter).list(page: 0, size: 20, range: range);

      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.path, '/api/medication-logs');
      expect(adapter.requests.single.uri.queryParameters, {
        'page': '0',
        'size': '20',
        'from': '2026-10-14',
        'to': '2026-11-12',
      });
      expect(page.items.single.notes, 'Sudah makan');
      expect(page.totalItems, 1);
    });

    test('status dikirim sebagai nilai enum HURUF BESAR, bersama medicationId', () async {
      final adapter = _ok(pageJson);

      await _repo(adapter).list(
        page: 2,
        size: 20,
        range: range,
        status: LogStatus.missed,
        medicationId: 'm1',
      );

      expect(adapter.requests.single.uri.queryParameters, {
        'page': '2',
        'size': '20',
        'from': '2026-10-14',
        'to': '2026-11-12',
        'status': 'MISSED',
        'medicationId': 'm1',
      });
    });
  });

  test('get: membaca satu log', () async {
    final adapter = _ok(_logJson);

    final log = await _repo(adapter).get('l1');

    expect(adapter.requests.single.path, '/api/medication-logs/l1');
    expect(log.status, LogStatus.taken);
    expect(log.scheduledAt, DateTime.utc(2026, 11, 12, 13));
  });

  group('updateLog', () {
    test('status saja: notes tidak dikirim (tidak berubah)', () async {
      final adapter = _ok(_logJson);

      await _repo(adapter).updateLog('l1', status: LogStatus.taken);

      expect(adapter.requests.single.method, 'PATCH');
      expect(adapter.requests.single.data, {'status': 'TAKEN'});
    });

    test('mengosongkan catatan: notes null eksplisit, status tetap dikirim', () async {
      final adapter = _ok(_logJson);

      await _repo(adapter).updateLog('l1', status: LogStatus.taken, notes: const Clear());

      final body = adapter.requests.single.data as Map;
      expect(body['status'], 'TAKEN');
      expect(body.containsKey('notes'), isTrue);
      expect(body['notes'], isNull);
    });

    test('mengisi catatan', () async {
      final adapter = _ok(_logJson);

      await _repo(adapter).updateLog(
        'l1',
        status: LogStatus.skipped,
        notes: const Assign('Lupa'),
      );

      expect(adapter.requests.single.data, {'status': 'SKIPPED', 'notes': 'Lupa'});
    });
  });

  group('adherence', () {
    test('mengirim rentang dan obat, membaca laporan', () async {
      final adapter = _ok({
        'totalScheduled': 60,
        'taken': 52,
        'skipped': 3,
        'missed': 5,
        'pending': 0,
        'adherencePercentage': 86.67,
      });

      final report = await _repo(adapter).adherence(range: range, medicationId: 'm1');

      expect(adapter.requests.single.path, '/api/medication-logs/adherence');
      expect(adapter.requests.single.uri.queryParameters, {
        'from': '2026-10-14',
        'to': '2026-11-12',
        'medicationId': 'm1',
      });
      expect(report.taken, 52);
      expect(report.adherencePercentage, 86.67);
    });

    test('tanpa obat: medicationId tidak dikirim', () async {
      final adapter = _ok({
        'totalScheduled': 0,
        'taken': 0,
        'skipped': 0,
        'missed': 0,
        'pending': 0,
        'adherencePercentage': null,
      });

      final report = await _repo(adapter).adherence(range: range);

      expect(adapter.requests.single.uri.queryParameters.containsKey('medicationId'), isFalse);
      expect(report.adherencePercentage, isNull);
    });
  });
}
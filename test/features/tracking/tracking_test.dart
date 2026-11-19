import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/presentation/log_status_messages.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';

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

void main() {
  final l10n = AppLocalizationsId();

  group('TrackingRepository.setStatus', () {
    test('mengirim HANYA status dan membaca log yang dikembalikan', () async {
      final adapter = _Recorder(
            (_) => _json(200, {
          'success': true,
          'message': 'OK',
          'data': {
            'id': 'l1',
            'medicationId': 'm1',
            'medicationName': 'Paracetamol',
            'scheduleId': 's1',
            'scheduleTimeId': 't1',
            'doseQuantity': 1.00,
            'doseUnit': 'TABLET',
            'scheduledAt': '2026-11-12T20:00:00+07:00',
            'status': 'TAKEN',
            'actionAt': '2026-11-12T20:05:11+07:00',
            'notes': null,
          },
        }),
      );
      final repo = TrackingRepository(
        api: ApiClient(
          Dio(BaseOptions(baseUrl: 'http://test.local'))..httpClientAdapter = adapter,
        ),
      );

      final log = await repo.setStatus('l1', LogStatus.taken);

      expect(adapter.requests.single.method, 'PATCH');
      expect(adapter.requests.single.path, '/api/medication-logs/l1');
      expect(adapter.requests.single.data, {'status': 'TAKEN'});
      expect(log.status, LogStatus.taken);
      expect(log.doseUnit, DoseUnit.tablet);
      expect(log.scheduledAt, DateTime.utc(2026, 11, 12, 13));
      expect(log.actionAt, DateTime.utc(2026, 11, 12, 13, 5, 11));
    });

    test('kembali ke PENDING mengirim PENDING', () async {
      final adapter = _Recorder(
            (_) => _json(200, {
          'success': true,
          'message': 'OK',
          'data': {
            'id': 'l1',
            'medicationName': 'Paracetamol',
            'doseQuantity': 1,
            'doseUnit': 'TABLET',
            'scheduledAt': '2026-11-12T20:00:00+07:00',
            'status': 'PENDING',
            'actionAt': null,
          },
        }),
      );
      final repo = TrackingRepository(
        api: ApiClient(
          Dio(BaseOptions(baseUrl: 'http://test.local'))..httpClientAdapter = adapter,
        ),
      );

      final log = await repo.setStatus('l1', LogStatus.pending);

      expect(adapter.requests.single.data, {'status': 'PENDING'});
      expect(log.actionAt, isNull);
      expect(log.medicationId, isNull);
    });
  });

  test('LogStatus.fromApi: nilai asing jatuh ke pending', () {
    expect(LogStatus.fromApi('MISSED'), LogStatus.missed);
    expect(LogStatus.fromApi('SESUATU'), LogStatus.pending);
  });

  group('logStatusFailureMessage', () {
    String message(String serverText) => logStatusFailureMessage(
      l10n,
      ValidationFailure(fieldErrors: {'status': serverText}),
    );

    test('melewati batas MISSED', () {
      expect(
        message('Cannot revert to PENDING after the missed threshold has passed'),
        l10n.logStatusRejectedMissed,
      );
      expect(
        message('Cannot change status from MISSED to PENDING'),
        l10n.logStatusRejectedMissed,
      );
    });

    test('dosis dibatalkan', () {
      expect(
        message('Cannot change status from CANCELLED to TAKEN'),
        l10n.logStatusRejectedCancelled,
      );
    });

    test('teks tak dikenal jatuh ke pesan umum', () {
      expect(message('Teks baru dari server'), l10n.logStatusRejected);
    });

    test('kegagalan non-422 memakai pesan umum aplikasi', () {
      expect(
        logStatusFailureMessage(l10n, const NetworkFailure()),
        l10n.failureNetwork,
      );
    });
  });
}
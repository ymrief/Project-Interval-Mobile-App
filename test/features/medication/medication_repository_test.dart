import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/domain/medication_input.dart';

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

const _medicationJson = {
  'id': 'm1',
  'name': 'Paracetamol',
  'dosage': '500 mg',
  'dosageForm': 'TABLET',
  'instructions': null,
  'notes': null,
  'imageUrl': null,
  'isActive': true,
  'createdAt': '2026-11-11T08:00:00+07:00',
  'updatedAt': '2026-11-11T08:00:00+07:00',
};

MedicationRepository _repo(_Recorder adapter) => MedicationRepository(
  api: ApiClient(
    Dio(BaseOptions(baseUrl: 'http://test.local'))..httpClientAdapter = adapter,
  ),
);

_Recorder _ok(Object? data) =>
    _Recorder((_) => _json(200, {'success': true, 'message': 'OK', 'data': data}));

void main() {
  group('list', () {
    final pageJson = {
      'items': [_medicationJson],
      'page': 0,
      'size': 20,
      'totalItems': 1,
      'totalPages': 1,
    };

    test('semua: parameter active tidak dikirim', () async {
      final adapter = _ok(pageJson);

      final page = await _repo(adapter).list(page: 0, size: 20);

      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.path, '/api/medications');
      expect(adapter.requests.single.uri.queryParameters, {'page': '0', 'size': '20'});
      expect(page.items.single.name, 'Paracetamol');
    });

    test('dijeda: active=false dikirim', () async {
      final adapter = _ok(pageJson);

      await _repo(adapter).list(page: 2, size: 20, active: false);

      expect(
        adapter.requests.single.uri.queryParameters,
        {'page': '2', 'size': '20', 'active': 'false'},
      );
    });
  });

  group('create', () {
    test('mengirim body tanpa field opsional yang kosong', () async {
      final adapter = _ok(_medicationJson);

      final created = await _repo(adapter).create(
        const NewMedication(name: 'Paracetamol', dosageForm: DosageForm.tablet, dosage: '500 mg'),
      );

      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.data, {
        'name': 'Paracetamol',
        'dosageForm': 'TABLET',
        'dosage': '500 mg',
      });
      expect(created.id, 'm1');
    });
  });

  group('update (PATCH)', () {
    test('hanya mengirim field yang berubah', () async {
      final adapter = _ok(_medicationJson);

      await _repo(adapter).update('m1', const MedicationPatch(name: 'Baru'));

      expect(adapter.requests.single.method, 'PATCH');
      expect(adapter.requests.single.path, '/api/medications/m1');
      expect(adapter.requests.single.data, {'name': 'Baru'});
    });

    test('mengosongkan field mengirim null eksplisit di body', () async {
      final adapter = _ok(_medicationJson);

      await _repo(adapter).update('m1', const MedicationPatch(notes: Clear()));

      final body = adapter.requests.single.data as Map;
      expect(body.containsKey('notes'), isTrue);
      expect(body['notes'], isNull);
    });

    test('setActive hanya mengirim isActive', () async {
      final adapter = _ok(_medicationJson);

      await _repo(adapter).setActive('m1', isActive: false);

      expect(adapter.requests.single.data, {'isActive': false});
    });
  });

  test('delete: DELETE tanpa body dan menerima 204', () async {
    final adapter = _Recorder((_) => ResponseBody.fromString('', 204));

    await _repo(adapter).delete('m1');

    expect(adapter.requests.single.method, 'DELETE');
    expect(adapter.requests.single.path, '/api/medications/m1');
  });
}
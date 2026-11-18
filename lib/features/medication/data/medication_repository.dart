import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/domain/medication_input.dart';

class MedicationRepository {
  MedicationRepository({required this._api});

  final ApiClient _api;

  /// [active] null = semua yang belum dihapus (parameter tidak dikirim).
  Future<PageResponse<Medication>> list({
    required int page,
    required int size,
    bool? active,
  }) =>
      _api.get(
        '/api/medications',
        query: {'page': page, 'size': size, 'active': active},
        parse: (data) => PageResponse.fromJson(data, Medication.fromJson),
      );

  Future<Medication> get(String id) =>
      _api.get('/api/medications/$id', parse: Medication.fromJson);

  Future<Medication> create(NewMedication medication) => _api.post(
    '/api/medications',
    body: medication.toJson(),
    parse: Medication.fromJson,
  );

  Future<Medication> update(String id, MedicationPatch patch) => _api.patch(
    '/api/medications/$id',
    body: patch.toJson(),
    parse: Medication.fromJson,
  );

  /// Menjeda membatalkan occurrence mendatang; melanjutkan menghidupkannya lagi.
  Future<Medication> setActive(String id, {required bool isActive}) =>
      update(id, MedicationPatch(isActive: isActive));

  /// Soft delete (204): jadwal ikut dihapus, riwayat tetap utuh.
  Future<void> delete(String id) => _api.send('DELETE', '/api/medications/$id');
}

final medicationRepositoryProvider = Provider<MedicationRepository>(
      (ref) => MedicationRepository(api: ref.watch(apiClientProvider)),
);
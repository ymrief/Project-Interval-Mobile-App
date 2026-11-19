import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';

class TrackingRepository {
  TrackingRepository({required this._api});

  final ApiClient _api;

  /// Mengubah status satu log. Aman diulang (idempotent): mengirim status yang
  /// sama tidak mengubah `actionAt`. `notes` tidak dikirim = tidak diubah.
  /// Klien tidak pernah mengirim `actionAt`; backend mengisinya.
  Future<MedicationLog> setStatus(String logId, LogStatus status) => _api.patch(
    '/api/medication-logs/$logId',
    body: {'status': status.apiValue},
    parse: MedicationLog.fromJson,
  );
}

final trackingRepositoryProvider = Provider<TrackingRepository>(
      (ref) => TrackingRepository(api: ref.watch(apiClientProvider)),
);
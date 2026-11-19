import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/tracking/domain/adherence_report.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';

class TrackingRepository {
  TrackingRepository({required this._api});

  final ApiClient _api;

  /// Riwayat dosis, terbaru dulu. [range] selalu dikirim eksplisit (tanggal lokal
  /// `YYYY-MM-DD`, inklusif). Tanpa `from`/`to`, server memakai 30 hari yang
  /// berakhir hari ini dan TIDAK memuat dosis mendatang.
  Future<PageResponse<MedicationLog>> list({
    required int page,
    required int size,
    required DateRange range,
    LogStatus? status,
    String? medicationId,
  }) =>
      _api.get(
        '/api/medication-logs',
        query: {
          'page': page,
          'size': size,
          'from': formatApiDate(range.from),
          'to': formatApiDate(range.to),
          'status': status?.apiValue,
          'medicationId': medicationId,
        },
        parse: (data) => PageResponse.fromJson(data, MedicationLog.fromJson),
      );

  Future<MedicationLog> get(String id) =>
      _api.get('/api/medication-logs/$id', parse: MedicationLog.fromJson);

  /// `status` WAJIB. Mengirim status yang sama dengan status saat ini diizinkan
  /// (idempotent; `actionAt` tidak berubah), itulah cara mengubah catatan saja.
  /// [notes]: [Keep] = tidak dikirim, [Clear] = `null` eksplisit.
  Future<MedicationLog> updateLog(
      String id, {
        required LogStatus status,
        PatchValue<String> notes = const Keep(),
      }) {
    final body = <String, Object?>{'status': status.apiValue};
    notes.writeTo(body, 'notes');
    return _api.patch(
      '/api/medication-logs/$id',
      body: body,
      parse: MedicationLog.fromJson,
    );
  }

  /// Hanya status (dipakai Beranda).
  Future<MedicationLog> setStatus(String logId, LogStatus status) =>
      updateLog(logId, status: status);

  Future<AdherenceReport> adherence({
    required DateRange range,
    String? medicationId,
  }) =>
      _api.get(
        '/api/medication-logs/adherence',
        query: {
          'from': formatApiDate(range.from),
          'to': formatApiDate(range.to),
          'medicationId': medicationId,
        },
        parse: AdherenceReport.fromJson,
      );
}

final trackingRepositoryProvider = Provider<TrackingRepository>(
      (ref) => TrackingRepository(api: ref.watch(apiClientProvider)),
);
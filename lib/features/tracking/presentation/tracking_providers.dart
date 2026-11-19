import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/adherence_report.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';
import 'package:interval_app/features/tracking/presentation/history_controller.dart';

/// Detail satu dosis, selalu dari server. Layar ini juga tujuan notifikasi (Tahap 9).
final logDetailProvider =
FutureProvider.autoDispose.family<MedicationLog, String>((ref, id) {
  ref.watch(currentUserIdProvider);
  return ref.watch(trackingRepositoryProvider).get(id);
});

/// Mengubah log sekaligus menyinkronkan riwayat, Beranda, dan adherence. Memakai
/// [Ref] milik provider, jadi aman walau layarnya sudah ditutup.
class LogActions {
  LogActions(this._ref);

  final Ref _ref;

  TrackingRepository get _repo => _ref.read(trackingRepositoryProvider);

  Future<MedicationLog> setStatus(String id, LogStatus status) async =>
      _sync(await _repo.updateLog(id, status: status));

  /// Mengubah catatan saja: kirim status SAAT INI (idempotent). Hanya sah untuk
  /// PENDING, TAKEN, SKIPPED (lihat `canEditNotes`).
  Future<MedicationLog> saveNotes(
      String id, {
        required LogStatus currentStatus,
        required PatchValue<String> notes,
      }) async =>
      _sync(await _repo.updateLog(id, status: currentStatus, notes: notes));

  MedicationLog _sync(MedicationLog log) {
    _ref.read(historyListProvider.notifier).upsert(log);
    _ref.invalidate(logDetailProvider(log.id));
    _ref.invalidate(adherenceReportProvider);
    _ref.invalidate(adherenceTrendProvider);
    // Dosis hari ini dan ringkasan ikut berubah bila log ini milik hari ini.
    unawaited(_ref.read(dashboardProvider.notifier).refresh());
    return log;
  }
}

final logActionsProvider = Provider<LogActions>(LogActions.new);

// ---------------------------------------------------------------------------
// Adherence
// ---------------------------------------------------------------------------

/// Filter layar adherence (rentang dan obat; status tidak dipakai).
class AdherenceFilterController extends Notifier<HistoryFilter> {
  @override
  HistoryFilter build() {
    ref.watch(currentUserIdProvider);
    return const HistoryFilter();
  }

  void setPreset(RangePreset preset, {DateRange? custom}) =>
      state = state.withPreset(preset, custom: custom);

  void setMedication(String? medicationId) =>
      state = state.withMedication(medicationId);
}

final adherenceFilterProvider =
NotifierProvider<AdherenceFilterController, HistoryFilter>(
  AdherenceFilterController.new,
);

/// Rentang efektif (tanggal lokal profil) untuk filter saat ini.
final adherenceRangeProvider = Provider<DateRange>((ref) {
  final filter = ref.watch(adherenceFilterProvider);
  final timezone = ref.watch(currentTimezoneProvider) ?? 'Asia/Jakarta';
  final now = nowInZone(timezone, nowUtc: ref.read(clockProvider)());
  return filter.rangeFor(DateTime.utc(now.year, now.month, now.day));
});

final adherenceReportProvider = FutureProvider.autoDispose<AdherenceReport>((ref) {
  ref.watch(currentUserIdProvider);
  final range = ref.watch(adherenceRangeProvider);
  final medicationId = ref.watch(adherenceFilterProvider.select((f) => f.medicationId));
  return ref
      .watch(trackingRepositoryProvider)
      .adherence(range: range, medicationId: medicationId);
});

class TrendPoint {
  const TrendPoint(this.range, this.report);

  final DateRange range;
  final AdherenceReport report;
}

/// Tren: satu panggilan adherence per kelompok hari (maksimal [maxTrendBuckets],
/// paralel). Backend hanya memberi agregat per rentang, jadi inilah cara
/// mendapatkan nilai per periode tanpa mengunduh seluruh riwayat.
final adherenceTrendProvider = FutureProvider.autoDispose<List<TrendPoint>>((ref) async {
  ref.watch(currentUserIdProvider);
  final range = ref.watch(adherenceRangeProvider);
  final medicationId = ref.watch(adherenceFilterProvider.select((f) => f.medicationId));
  final repo = ref.watch(trackingRepositoryProvider);
  final buckets = bucketRanges(range);
  final reports = await Future.wait([
    for (final bucket in buckets)
      repo.adherence(range: bucket, medicationId: medicationId),
  ]);
  return [
    for (var i = 0; i < buckets.length; i++) TrendPoint(buckets[i], reports[i]),
  ];
});
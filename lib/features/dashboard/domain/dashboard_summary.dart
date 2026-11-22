import 'package:interval_app/features/tracking/domain/log_status.dart';

/// `GET /api/dashboard/summary` (Bagian 5.7).
class DashboardSummary {
  const DashboardSummary({
    required this.activeMedicationCount,
    required this.todayScheduledCount,
    required this.todayTakenCount,
    required this.todaySkippedCount,
    required this.todayPendingCount,
    required this.todayMissedCount,
    this.weeklyAdherencePercentage,
  });

  factory DashboardSummary.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return DashboardSummary(
      activeMedicationCount: (map['activeMedicationCount'] as num).toInt(),
      todayScheduledCount: (map['todayScheduledCount'] as num).toInt(),
      todayTakenCount: (map['todayTakenCount'] as num).toInt(),
      todaySkippedCount: (map['todaySkippedCount'] as num).toInt(),
      todayPendingCount: (map['todayPendingCount'] as num).toInt(),
      todayMissedCount: (map['todayMissedCount'] as num).toInt(),
      weeklyAdherencePercentage:
      (map['weeklyAdherencePercentage'] as num?)?.toDouble(),
    );
  }

  final int activeMedicationCount;

  /// taken + skipped + pending + missed (tanpa CANCELLED).
  final int todayScheduledCount;
  final int todayTakenCount;
  final int todaySkippedCount;
  final int todayPendingCount;
  final int todayMissedCount;

  /// Adherence 7 hari lokal terakhir. NULL (bukan 0) bila tidak ada dosis yang
  /// dihitung: tampilkan strip, bukan "0%".
  final double? weeklyAdherencePercentage;

  /// Hitungan setelah satu dosis berpindah status (untuk optimistic update).
  /// Tidak menyentuh adherence mingguan: itu butuh data 7 hari, jadi diambil
  /// ulang dari server setelah perubahan berhasil.
  DashboardSummary moveDose({required LogStatus from, required LogStatus to}) {
    if (from == to) return this;
    int delta(LogStatus counted) =>
        (to == counted ? 1 : 0) - (from == counted ? 1 : 0);
    int atLeastZero(int value) => value < 0 ? 0 : value;

    return DashboardSummary(
      activeMedicationCount: activeMedicationCount,
      todayScheduledCount: todayScheduledCount,
      todayTakenCount: atLeastZero(todayTakenCount + delta(LogStatus.taken)),
      todaySkippedCount: atLeastZero(todaySkippedCount + delta(LogStatus.skipped)),
      todayPendingCount: atLeastZero(todayPendingCount + delta(LogStatus.pending)),
      todayMissedCount: atLeastZero(todayMissedCount + delta(LogStatus.missed)),
      weeklyAdherencePercentage: weeklyAdherencePercentage,
    );
  }

  Map<String, Object?> toJson() => {
    'activeMedicationCount': activeMedicationCount,
    'todayScheduledCount': todayScheduledCount,
    'todayTakenCount': todayTakenCount,
    'todaySkippedCount': todaySkippedCount,
    'todayPendingCount': todayPendingCount,
    'todayMissedCount': todayMissedCount,
    'weeklyAdherencePercentage': weeklyAdherencePercentage,
  };
}
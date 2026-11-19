import 'package:interval_app/features/dashboard/domain/dashboard_summary.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';

/// Bawaan: 12 Nov 2026 13:00 UTC = 20:00 WIB.
TodayDose fakeDose({
  String logId = 'l1',
  String name = 'Paracetamol',
  LogStatus status = LogStatus.pending,
  DateTime? scheduledAt,
  DateTime? actionAt,
  String? instructions,
}) =>
    TodayDose(
      logId: logId,
      medicationId: 'm1',
      medicationName: name,
      doseQuantity: 1,
      doseUnit: DoseUnit.tablet,
      scheduledAt: scheduledAt ?? DateTime.utc(2026, 11, 12, 13),
      status: status,
      actionAt: actionAt,
      instructions: instructions,
    );

/// Bawaan konsisten: 2 + 0 + 3 + 1 = 6 dosis.
DashboardSummary fakeSummary({
  int active = 3,
  int scheduled = 6,
  int taken = 2,
  int skipped = 0,
  int pending = 3,
  int missed = 1,
  double? weekly = 80,
}) =>
    DashboardSummary(
      activeMedicationCount: active,
      todayScheduledCount: scheduled,
      todayTakenCount: taken,
      todaySkippedCount: skipped,
      todayPendingCount: pending,
      todayMissedCount: missed,
      weeklyAdherencePercentage: weekly,
    );

MedicationLog fakeLog(String id, LogStatus status, {DateTime? actionAt}) =>
    MedicationLog(
      id: id,
      medicationId: 'm1',
      medicationName: 'Paracetamol',
      doseQuantity: 1,
      doseUnit: DoseUnit.tablet,
      scheduledAt: DateTime.utc(2026, 11, 12, 13),
      status: status,
      actionAt: actionAt,
    );
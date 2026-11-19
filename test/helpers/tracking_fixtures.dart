import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/tracking/domain/adherence_report.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';

/// Bawaan: 12 Nov 2026 13:00 UTC = 20:00 WIB.
MedicationLog fakeHistoryLog({
  String id = 'l1',
  String name = 'Paracetamol',
  LogStatus status = LogStatus.taken,
  DateTime? scheduledAt,
  DateTime? actionAt,
  String? notes,
}) =>
    MedicationLog(
      id: id,
      medicationId: 'm1',
      medicationName: name,
      doseQuantity: 1,
      doseUnit: DoseUnit.tablet,
      scheduledAt: scheduledAt ?? DateTime.utc(2026, 11, 12, 13),
      status: status,
      actionAt: actionAt,
      notes: notes,
    );

AdherenceReport fakeReport({
  int total = 60,
  int taken = 52,
  int skipped = 3,
  int missed = 5,
  int pending = 0,
  double? percentage = 86.67,
}) =>
    AdherenceReport(
      totalScheduled: total,
      taken: taken,
      skipped: skipped,
      missed: missed,
      pending: pending,
      adherencePercentage: percentage,
    );
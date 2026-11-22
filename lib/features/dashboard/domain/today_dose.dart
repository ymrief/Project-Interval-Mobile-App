import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';

/// Satu baris `GET /api/dashboard/today`.
class TodayDose {
  const TodayDose({
    required this.logId,
    this.medicationId,
    required this.medicationName,
    this.dosage,
    required this.doseQuantity,
    required this.doseUnit,
    required this.scheduledAt,
    required this.status,
    this.actionAt,
    this.instructions,
  });

  factory TodayDose.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    final actionAt = map['actionAt'] as String?;
    return TodayDose(
      logId: map['logId'] as String,
      medicationId: map['medicationId'] as String?,
      medicationName: map['medicationName'] as String,
      dosage: map['dosage'] as String?,
      doseQuantity: (map['doseQuantity'] as num).toDouble(),
      doseUnit: DoseUnit.fromApi(map['doseUnit'] as String?),
      // Instan UTC; tampilkan lewat inZone(...) di zona profil.
      scheduledAt: DateTime.parse(map['scheduledAt'] as String),
      status: LogStatus.fromApi(map['status'] as String?),
      actionAt: actionAt == null ? null : DateTime.parse(actionAt),
      instructions: map['instructions'] as String?,
    );
  }

  final String logId;
  final String? medicationId;

  /// Snapshot saat log dibuat.
  final String medicationName;
  final String? dosage;
  final double doseQuantity;
  final DoseUnit doseUnit;
  final DateTime scheduledAt;
  final LogStatus status;
  final DateTime? actionAt;
  final String? instructions;

  /// Salinan dengan status baru. [actionAt] diberikan eksplisit (termasuk null,
  /// untuk kembali ke PENDING), jadi bukan `copyWith` biasa.
  TodayDose withStatus(LogStatus status, DateTime? actionAt) => TodayDose(
    logId: logId,
    medicationId: medicationId,
    medicationName: medicationName,
    dosage: dosage,
    doseQuantity: doseQuantity,
    doseUnit: doseUnit,
    scheduledAt: scheduledAt,
    status: status,
    actionAt: actionAt,
    instructions: instructions,
  );

  /// Bentuk yang sama dengan JSON API, sehingga [TodayDose.fromJson] bisa
  /// membacanya kembali dari cache.
  Map<String, Object?> toJson() => {
    'logId': logId,
    'medicationId': medicationId,
    'medicationName': medicationName,
    'dosage': dosage,
    'doseQuantity': doseQuantity,
    'doseUnit': doseUnit.apiValue,
    'scheduledAt': scheduledAt.toUtc().toIso8601String(),
    'status': status.apiValue,
    'actionAt': actionAt?.toUtc().toIso8601String(),
    'instructions': instructions,
  };
}
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';

/// Objek Medication Log (Bagian 5.6). `medicationName`, `doseQuantity`, dan
/// `doseUnit` adalah snapshot saat log dibuat. Id induk bisa null bila induknya
/// sudah dihapus permanen.
class MedicationLog {
  const MedicationLog({
    required this.id,
    this.medicationId,
    required this.medicationName,
    this.scheduleId,
    this.scheduleTimeId,
    required this.doseQuantity,
    required this.doseUnit,
    required this.scheduledAt,
    required this.status,
    this.actionAt,
    this.notes,
  });

  factory MedicationLog.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    final actionAt = map['actionAt'] as String?;
    return MedicationLog(
      id: map['id'] as String,
      medicationId: map['medicationId'] as String?,
      medicationName: map['medicationName'] as String,
      scheduleId: map['scheduleId'] as String?,
      scheduleTimeId: map['scheduleTimeId'] as String?,
      doseQuantity: (map['doseQuantity'] as num).toDouble(),
      doseUnit: DoseUnit.fromApi(map['doseUnit'] as String?),
      // Instan UTC; tampilkan lewat inZone(...) di zona profil.
      scheduledAt: DateTime.parse(map['scheduledAt'] as String),
      status: LogStatus.fromApi(map['status'] as String?),
      actionAt: actionAt == null ? null : DateTime.parse(actionAt),
      notes: map['notes'] as String?,
    );
  }

  final String id;
  final String? medicationId;
  final String medicationName;
  final String? scheduleId;
  final String? scheduleTimeId;
  final double doseQuantity;
  final DoseUnit doseUnit;
  final DateTime scheduledAt;
  final LogStatus status;

  /// Diisi backend saat menjadi TAKEN atau SKIPPED; null untuk status lain.
  final DateTime? actionAt;
  final String? notes;
}
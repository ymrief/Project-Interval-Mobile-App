import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/schedule/domain/clock_time.dart';

enum FrequencyType {
  daily('DAILY'),
  weekly('WEEKLY'),
  interval('INTERVAL');

  const FrequencyType(this.apiValue);

  final String apiValue;

  /// Tidak ada nilai bawaan yang aman: salah menafsirkan jenis jadwal berarti
  /// menampilkan aturan yang keliru, jadi nilai asing dilaporkan sebagai kesalahan.
  static FrequencyType fromApi(String? value) => values.firstWhere(
        (f) => f.apiValue == value,
    orElse: () => throw FormatException('frequencyType tidak dikenal', value),
  );
}

enum DoseUnit {
  tablet('TABLET'),
  capsule('CAPSULE'),
  ml('ML'),
  drop('DROP'),
  other('OTHER');

  const DoseUnit(this.apiValue);

  final String apiValue;

  static DoseUnit fromApi(String? value) =>
      values.firstWhere((u) => u.apiValue == value, orElse: () => other);

  /// Satuan bawaan form jadwal baru, mengikuti bentuk obatnya.
  static DoseUnit forDosageForm(DosageForm form) => switch (form) {
    DosageForm.tablet => tablet,
    DosageForm.capsule => capsule,
    DosageForm.syrup => ml,
    DosageForm.drops => drop,
    DosageForm.other => other,
  };
}

class ScheduleTime {
  const ScheduleTime({this.id, required this.time, this.dayOfWeek});

  factory ScheduleTime.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return ScheduleTime(
      id: map['id'] as String?,
      time: ClockTime.fromApi(map['scheduledTime'] as String),
      dayOfWeek: (map['dayOfWeek'] as num?)?.toInt(),
    );
  }

  /// Null untuk baris yang belum disimpan.
  final String? id;
  final ClockTime time;

  /// 1 = Senin ... 7 = Minggu; hanya untuk jadwal WEEKLY.
  final int? dayOfWeek;

  /// Bentuk untuk body create dan PATCH (tanpa `id`).
  Map<String, Object?> toJson() => {
    'scheduledTime': time.toApi(),
    'dayOfWeek': ?dayOfWeek,
  };
}

class Schedule {
  const Schedule({
    required this.id,
    required this.medicationId,
    required this.frequencyType,
    this.intervalDays,
    required this.doseQuantity,
    required this.doseUnit,
    required this.startDate,
    this.endDate,
    required this.isActive,
    required this.times,
  });

  factory Schedule.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    final endDate = map['endDate'] as String?;
    return Schedule(
      id: map['id'] as String,
      medicationId: map['medicationId'] as String,
      frequencyType: FrequencyType.fromApi(map['frequencyType'] as String?),
      intervalDays: (map['intervalDays'] as num?)?.toInt(),
      doseQuantity: (map['doseQuantity'] as num).toDouble(),
      doseUnit: DoseUnit.fromApi(map['doseUnit'] as String?),
      startDate: parseApiDate(map['startDate'] as String),
      endDate: endDate == null ? null : parseApiDate(endDate),
      isActive: map['isActive'] as bool,
      times: [
        for (final t in map['times'] as List<dynamic>) ScheduleTime.fromJson(t),
      ],
    );
  }

  final String id;
  final String medicationId;
  final FrequencyType frequencyType;

  /// Hanya untuk INTERVAL.
  final int? intervalDays;
  final double doseQuantity;
  final DoseUnit doseUnit;

  /// Tanggal tanpa zona (tengah malam UTC); hanya Y/M/D yang bermakna.
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;

  /// Terurut dari server (per hari, lalu jam).
  final List<ScheduleTime> times;
}
import 'dart:math' as math;

import 'package:interval_app/features/tracking/domain/log_status.dart';

/// Rentang maksimal yang diterima backend untuk riwayat dan adherence (Bagian 5.6).
const maxHistoryDays = 366;

/// Jumlah batang terbanyak pada grafik tren (satu panggilan adherence per batang).
const maxTrendBuckets = 12;

DateTime shiftDays(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

/// Rentang tanggal LOKAL (zona profil), inklusif di kedua ujung. Hanya tahun,
/// bulan, dan hari yang bermakna (tengah malam UTC).
class DateRange {
  const DateRange(this.from, this.to);

  final DateTime from;
  final DateTime to;

  /// Jumlah hari, kedua ujung dihitung.
  int get days => to.difference(from).inDays + 1;

  /// Dihitung inklusif, sedikit lebih ketat daripada server bila server hanya
  /// menghitung selisih: lebih baik menolak lebih awal daripada menerima 422.
  bool get withinLimit => days <= maxHistoryDays;

  @override
  bool operator ==(Object other) =>
      other is DateRange && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => 'DateRange($from..$to)';
}

enum RangePreset { last30Days, last7Days, today, upcoming, custom }

/// Rentang untuk [preset] relatif terhadap [today] (tanggal lokal).
/// Selalu eksplisit, tidak menyerahkan ke bawaan server, agar yang tampil di
/// layar sama persis dengan yang dikirim (dan bisa dibandingkan dengan Swagger).
DateRange rangeForPreset(RangePreset preset, DateTime today, {DateRange? custom}) =>
    switch (preset) {
      RangePreset.last30Days => DateRange(shiftDays(today, -29), today),
      RangePreset.last7Days => DateRange(shiftDays(today, -6), today),
      RangePreset.today => DateRange(today, today),
    // Occurrence hanya dibuat 48 jam ke depan.
      RangePreset.upcoming => DateRange(today, shiftDays(today, 2)),
      RangePreset.custom => custom ?? DateRange(shiftDays(today, -29), today),
    };

/// Filter riwayat (juga dipakai layar adherence, yang mengabaikan [status]).
class HistoryFilter {
  const HistoryFilter({
    this.preset = RangePreset.last30Days,
    this.customRange,
    this.status,
    this.medicationId,
  });

  final RangePreset preset;
  final DateRange? customRange;
  final LogStatus? status;
  final String? medicationId;

  HistoryFilter withPreset(RangePreset preset, {DateRange? custom}) => HistoryFilter(
    preset: preset,
    customRange: custom,
    status: status,
    medicationId: medicationId,
  );

  HistoryFilter withStatus(LogStatus? status) => HistoryFilter(
    preset: preset,
    customRange: customRange,
    status: status,
    medicationId: medicationId,
  );

  HistoryFilter withMedication(String? medicationId) => HistoryFilter(
    preset: preset,
    customRange: customRange,
    status: status,
    medicationId: medicationId,
  );

  DateRange rangeFor(DateTime today) =>
      rangeForPreset(preset, today, custom: customRange);
}

/// Membagi [range] menjadi paling banyak [maxBuckets] kelompok berurutan dengan
/// panjang hari sama (kelompok terakhir boleh lebih pendek), tanpa celah dan
/// tanpa tumpang tindih.
List<DateRange> bucketRanges(DateRange range, {int maxBuckets = maxTrendBuckets}) {
  final length = math.max(1, (range.days / maxBuckets).ceil());
  final buckets = <DateRange>[];
  var start = range.from;
  while (!start.isAfter(range.to)) {
    final end = shiftDays(start, length - 1);
    buckets.add(DateRange(start, end.isAfter(range.to) ? range.to : end));
    start = shiftDays(start, length);
  }
  return buckets;
}
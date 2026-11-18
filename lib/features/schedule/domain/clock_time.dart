import 'package:interval_app/core/time/time_utils.dart';

/// Jam dinding tanpa tanggal dan zona (`HH:mm`), seperti `scheduledTime` di API.
/// Sengaja bukan `TimeOfDay` agar domain tidak bergantung pada Flutter.
class ClockTime implements Comparable<ClockTime> {
  const ClockTime(this.hour, this.minute)
      : assert(hour >= 0 && hour < 24),
        assert(minute >= 0 && minute < 60);

  /// Dari `HH:mm:ss` atau `HH:mm`. Detik diabaikan: klien selalu mengirim `:00`.
  factory ClockTime.fromApi(String value) {
    final parts = value.split(':');
    if (parts.length < 2) {
      throw FormatException('Jam harus berformat HH:mm:ss', value);
    }
    return ClockTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  final int hour;
  final int minute;

  int get minutesOfDay => hour * 60 + minute;

  /// `HH:mm:00` untuk dikirim ke backend.
  String toApi() => formatApiTime(hour, minute);

  /// `08:00` untuk ditampilkan.
  String format() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  ClockTime plusHours(int hours) => ClockTime((hour + hours) % 24, minute);

  @override
  int compareTo(ClockTime other) => minutesOfDay.compareTo(other.minutesOfDay);

  @override
  bool operator ==(Object other) =>
      other is ClockTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => 'ClockTime(${format()})';
}
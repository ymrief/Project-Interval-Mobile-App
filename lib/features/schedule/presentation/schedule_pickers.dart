import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:material_ui/material_ui.dart';

/// Pemilih jam dan tanggal, dibungkus agar test widget bisa menjawabnya tanpa
/// mengoperasikan dialog bawaan Flutter.
abstract interface class SchedulePickers {
  Future<ClockTime?> pickTime(BuildContext context, ClockTime initial);

  /// Mengembalikan tanggal tanpa zona (tengah malam UTC), atau null bila dibatalkan.
  Future<DateTime?> pickDate(
      BuildContext context, {
        required DateTime initial,
        required DateTime first,
        required DateTime last,
      });
}

class MaterialSchedulePickers implements SchedulePickers {
  const MaterialSchedulePickers();

  @override
  Future<ClockTime?> pickTime(BuildContext context, ClockTime initial) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    return picked == null ? null : ClockTime(picked.hour, picked.minute);
  }

  @override
  Future<DateTime?> pickDate(
      BuildContext context, {
        required DateTime initial,
        required DateTime first,
        required DateTime last,
      }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    return picked == null ? null : DateTime.utc(picked.year, picked.month, picked.day);
  }
}

final schedulePickersProvider = Provider<SchedulePickers>(
      (ref) => const MaterialSchedulePickers(),
);
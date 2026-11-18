import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:interval_app/features/schedule/presentation/schedule_pickers.dart';
import 'package:material_ui/material_ui.dart';

/// Menjawab pemilih jam dari antrean [times] dan pemilih tanggal dengan [date].
class FakeSchedulePickers implements SchedulePickers {
  FakeSchedulePickers({this.times = const [], this.date});

  final List<ClockTime> times;
  DateTime? date;
  int timePicks = 0;
  int datePicks = 0;

  @override
  Future<ClockTime?> pickTime(BuildContext context, ClockTime initial) async =>
      timePicks < times.length ? times[timePicks++] : null;

  @override
  Future<DateTime?> pickDate(
      BuildContext context, {
        required DateTime initial,
        required DateTime first,
        required DateTime last,
      }) async {
    datePicks++;
    return date;
  }
}
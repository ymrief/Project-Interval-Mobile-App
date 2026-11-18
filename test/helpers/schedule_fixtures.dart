import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';

Schedule fakeSchedule({
  String id = 's1',
  String medicationId = 'm1',
  FrequencyType frequencyType = FrequencyType.daily,
  int? intervalDays,
  double doseQuantity = 1,
  DoseUnit doseUnit = DoseUnit.tablet,
  DateTime? startDate,
  DateTime? endDate,
  bool isActive = true,
  List<ScheduleTime>? times,
}) =>
    Schedule(
      id: id,
      medicationId: medicationId,
      frequencyType: frequencyType,
      intervalDays: intervalDays,
      doseQuantity: doseQuantity,
      doseUnit: doseUnit,
      startDate: startDate ?? DateTime.utc(2026, 11, 11),
      endDate: endDate,
      isActive: isActive,
      times: times ??
          const [
            ScheduleTime(id: 't1', time: ClockTime(8, 0)),
            ScheduleTime(id: 't2', time: ClockTime(20, 0)),
          ],
    );

ScheduleTime weeklyTime(int hour, int minute, int day) =>
    ScheduleTime(time: ClockTime(hour, minute), dayOfWeek: day);
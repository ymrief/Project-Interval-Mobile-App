import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/dashboard/domain/dashboard_summary.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/schedule/data/schedule_repository.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';

/// Pengganti netral: tidak ada dosis hari ini.
class EmptyDashboardRepository implements DashboardRepository {
  @override
  Future<List<TodayDose>> today() async => const [];

  @override
  Future<DashboardSummary> summary() async => const DashboardSummary(
    activeMedicationCount: 0,
    todayScheduledCount: 0,
    todayTakenCount: 0,
    todaySkippedCount: 0,
    todayPendingCount: 0,
    todayMissedCount: 0,
  );
}

/// Pengganti netral: obat tanpa jadwal.
class EmptyScheduleRepository implements ScheduleRepository {
  @override
  Future<List<Schedule>> listForMedication(String medicationId) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    'EmptyScheduleRepository: ${invocation.memberName} tidak diharapkan dipanggil',
  );
}
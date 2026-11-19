import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/features/schedule/data/schedule_repository.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/domain/schedule_input.dart';

/// Jadwal satu obat (semua yang belum dihapus, termasuk yang dijeda).
final schedulesForMedicationProvider =
FutureProvider.autoDispose.family<List<Schedule>, String>((ref, medicationId) {
  ref.watch(currentUserIdProvider);
  return ref.watch(scheduleRepositoryProvider).listForMedication(medicationId);
});

final scheduleDetailProvider =
FutureProvider.autoDispose.family<Schedule, String>((ref, id) {
  ref.watch(currentUserIdProvider);
  return ref.watch(scheduleRepositoryProvider).get(id);
});

/// Mutasi jadwal sekaligus menyegarkan daftar jadwal dan daftar dosis hari ini
/// (backend menghitung ulang occurrence). Memakai [Ref] milik provider, jadi aman
/// walau layarnya sudah ditutup saat permintaan masih berjalan.
class ScheduleActions {
  ScheduleActions(this._ref);

  final Ref _ref;

  ScheduleRepository get _repo => _ref.read(scheduleRepositoryProvider);

  Future<Schedule> create(String medicationId, NewSchedule schedule) async {
    final created = await _repo.create(medicationId, schedule);
    _refresh(created.medicationId);
    return created;
  }

  Future<Schedule> update(String id, SchedulePatch patch) async {
    final updated = await _repo.update(id, patch);
    _refresh(updated.medicationId);
    _ref.invalidate(scheduleDetailProvider(id));
    return updated;
  }

  Future<Schedule> setActive(String id, {required bool isActive}) =>
      update(id, SchedulePatch(isActive: isActive));

  Future<void> delete({required String medicationId, required String id}) async {
    await _repo.delete(id);
    // Detail sengaja tidak diinvalidasi: memuat ulang jadwal yang sudah
    // terhapus hanya menghasilkan 404 sesaat sebelum layar ditutup.
    _refresh(medicationId);
  }

  void _refresh(String medicationId) {
    _ref.invalidate(schedulesForMedicationProvider(medicationId));
    // refresh() (bukan invalidate) agar daftar tetap tampil selama dimuat ulang.
    unawaited(_ref.read(dashboardProvider.notifier).refresh());
  }
}

final scheduleActionsProvider = Provider<ScheduleActions>(ScheduleActions.new);
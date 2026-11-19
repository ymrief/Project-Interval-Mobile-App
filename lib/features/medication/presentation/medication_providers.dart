import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/domain/medication_input.dart';
import 'package:interval_app/features/medication/presentation/medication_list_controller.dart';
import 'package:interval_app/features/schedule/presentation/schedule_providers.dart';

/// Detail satu obat, selalu diambil dari server. Dilepas otomatis saat layar
/// ditutup, dan ikut dibuang saat pengguna berganti.
final medicationDetailProvider =
FutureProvider.autoDispose.family<Medication, String>((ref, id) {
  ref.watch(currentUserIdProvider);
  return ref.watch(medicationRepositoryProvider).get(id);
});

/// Mutasi obat sekaligus menyinkronkan daftar, detail, jadwal, dan dosis hari
/// ini. Memakai [Ref] milik provider (bukan WidgetRef), jadi aman dipanggil
/// walau layar sudah ditutup saat permintaan masih berjalan.
class MedicationActions {
  MedicationActions(this._ref);

  final Ref _ref;

  MedicationRepository get _repo => _ref.read(medicationRepositoryProvider);
  MedicationListController get _list =>
      _ref.read(medicationListProvider.notifier);

  Future<Medication> create(NewMedication draft) async {
    final created = await _repo.create(draft);
    _list.upsert(created);
    return created;
  }

  Future<Medication> update(String id, MedicationPatch patch) async {
    final updated = await _repo.update(id, patch);
    _list.upsert(updated);
    _ref.invalidate(medicationDetailProvider(id));
    _refreshDerived(id);
    return updated;
  }

  Future<Medication> setActive(String id, {required bool isActive}) =>
      update(id, MedicationPatch(isActive: isActive));

  Future<void> delete(String id) async {
    await _repo.delete(id);
    _list.remove(id);
    _refreshDerived(id);
  }

  /// Menjeda atau menghapus obat membatalkan occurrence mendatangnya di server,
  /// jadi jadwal dan daftar dosis hari ini ikut disegarkan.
  void _refreshDerived(String medicationId) {
    _ref.invalidate(schedulesForMedicationProvider(medicationId));
    // refresh() (bukan invalidate) agar daftar tetap tampil selama dimuat ulang.
    unawaited(_ref.read(dashboardProvider.notifier).refresh());
  }
}

final medicationActionsProvider = Provider<MedicationActions>(
  MedicationActions.new,
);
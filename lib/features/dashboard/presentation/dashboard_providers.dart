import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';

/// Dosis hari ini. Diinvalidasi setiap kali jadwal atau obat berubah, karena
/// backend menghitung ulang occurrence dan daftar ini harus mengikuti.
final todayDosesProvider = FutureProvider.autoDispose<List<TodayDose>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(dashboardRepositoryProvider).today();
});
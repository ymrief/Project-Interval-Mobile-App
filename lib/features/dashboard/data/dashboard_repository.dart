import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';

class DashboardRepository {
  DashboardRepository({required this._api});

  final ApiClient _api;

  /// Dosis hari ini menurut timezone profil, urut waktu naik, tanpa yang
  /// dibatalkan. Tahap 7 menambahkan `summary` di sini.
  Future<List<TodayDose>> today() => _api.get(
    '/api/dashboard/today',
    parse: (data) => [
      for (final item in data as List<dynamic>) TodayDose.fromJson(item),
    ],
  );
}

final dashboardRepositoryProvider = Provider<DashboardRepository>(
      (ref) => DashboardRepository(api: ref.watch(apiClientProvider)),
);
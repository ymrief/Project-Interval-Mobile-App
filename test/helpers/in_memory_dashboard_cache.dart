import 'package:interval_app/features/dashboard/data/dashboard_cache.dart';

class InMemoryDashboardCache implements DashboardCache {
  CachedDashboard? value;
  int writes = 0;

  @override
  Future<CachedDashboard?> read() async => value;

  @override
  Future<void> write(CachedDashboard value) async {
    writes++;
    this.value = value;
  }

  @override
  Future<void> clear() async => value = null;
}
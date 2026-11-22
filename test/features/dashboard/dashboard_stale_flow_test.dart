import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/dashboard/data/dashboard_cache.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/dashboard_fixtures.dart';
import '../../helpers/in_memory_dashboard_cache.dart';

class _MockDashboardRepository extends Mock implements DashboardRepository {}

void main() {
  final l10n = AppLocalizationsId();

  setUpAll(initTimeSupport);

  testWidgets('tanpa jaringan: dosis dari cache tetap tampil dengan waktu terakhir diperbarui', (tester) async {
    final dashboard = _MockDashboardRepository();
    when(() => dashboard.today()).thenAnswer((_) async => throw const NetworkFailure());
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
    final cache = InMemoryDashboardCache()
      ..value = CachedDashboard(
        userId: 'u1',
        date: '2026-11-12',
        savedAt: DateTime.utc(2026, 11, 12, 12, 30), // 19:30 WIB
        doses: [fakeDose(logId: 'l1', name: 'Paracetamol')],
        summary: fakeSummary(),
      );

    await pumpAuthenticatedApp(
      tester,
      dashboardRepository: dashboard,
      dashboardCache: cache,
    );

    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.byKey(const Key('dashboard_stale_notice')), findsOneWidget);
    expect(find.text(l10n.todayStaleNotice('19:30')), findsOneWidget);
    expect(find.text(l10n.todayDosesFailed), findsNothing); // bukan layar error
  });

  testWidgets('jaringan kembali: Coba lagi mengganti data basi dan menghapus penanda', (tester) async {
    final dashboard = _MockDashboardRepository();
    when(() => dashboard.today()).thenAnswer((_) async => throw const NetworkFailure());
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
    final cache = InMemoryDashboardCache()
      ..value = CachedDashboard(
        userId: 'u1',
        date: '2026-11-12',
        savedAt: DateTime.utc(2026, 11, 12, 12, 30),
        doses: [fakeDose(logId: 'lama', name: 'Dosis lama')],
        summary: fakeSummary(),
      );
    await pumpAuthenticatedApp(
      tester,
      dashboardRepository: dashboard,
      dashboardCache: cache,
    );

    when(() => dashboard.today())
        .thenAnswer((_) async => [fakeDose(logId: 'baru', name: 'Dosis baru')]);
    await tester.tap(find.byKey(const Key('dashboard_stale_retry')));
    await tester.pumpAndSettle();

    expect(find.text('Dosis baru'), findsOneWidget);
    expect(find.text('Dosis lama'), findsNothing);
    expect(find.byKey(const Key('dashboard_stale_notice')), findsNothing);
  });

  testWidgets('data segar dari server: tidak ada penanda basi', (tester) async {
    final dashboard = _MockDashboardRepository();
    when(() => dashboard.today()).thenAnswer((_) async => [fakeDose()]);
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());

    await pumpAuthenticatedApp(tester, dashboardRepository: dashboard);

    expect(find.byKey(const Key('dashboard_stale_notice')), findsNothing);
  });
}
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/network/network_status.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:interval_app/core/time/time_utils.dart';

import '../helpers/app_harness.dart';
import '../helpers/dashboard_fixtures.dart';

class _MockDashboardRepository extends Mock implements DashboardRepository {}

void main() {
  final l10n = AppLocalizationsId();
  setUpAll(initTimeSupport);

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(IntervalApp)));

  testWidgets('tanpa jaringan: banner muncul, lalu hilang saat tersambung kembali', (tester) async {
    await pumpAuthenticatedApp(tester);
    expect(find.byKey(const Key('offline_banner')), findsNothing);

    containerOf(tester).read(networkOnlineProvider.notifier).report(online: false);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline_banner')), findsOneWidget);
    expect(find.text(l10n.offlineBanner), findsOneWidget);

    containerOf(tester).read(networkOnlineProvider.notifier).report(online: true);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline_banner')), findsNothing);
  });

  testWidgets('banner bisa ditutup', (tester) async {
    await pumpAuthenticatedApp(tester);
    containerOf(tester).read(networkOnlineProvider.notifier).report(online: false);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('offline_banner_close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline_banner')), findsNothing);
  });

  testWidgets('Coba lagi pada banner memuat ulang Beranda', (tester) async {
    final dashboard = _MockDashboardRepository();
    when(() => dashboard.today()).thenAnswer((_) async => const []);
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
    await pumpAuthenticatedApp(tester, dashboardRepository: dashboard);
    containerOf(tester).read(networkOnlineProvider.notifier).report(online: false);
    await tester.pumpAndSettle();
    clearInteractions(dashboard);

    await tester.tap(find.byKey(const Key('offline_banner_retry')));
    await tester.pumpAndSettle();

    verify(() => dashboard.today()).called(1);
  });

  testWidgets('banner tetap tampil saat berpindah layar', (tester) async {
    await pumpAuthenticatedApp(tester);
    containerOf(tester).read(networkOnlineProvider.notifier).report(online: false);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home_profile_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline_banner')), findsOneWidget);
  });
}
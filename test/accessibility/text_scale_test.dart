import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/app_harness.dart';
import '../helpers/dashboard_fixtures.dart';
import '../helpers/medication_fixtures.dart';
import '../helpers/tracking_fixtures.dart';

class _MockDashboardRepository extends Mock implements DashboardRepository {}

class _MockMedicationRepository extends Mock implements MedicationRepository {}

class _MockTrackingRepository extends Mock implements TrackingRepository {}

void main() {
  setUpAll(() {
    initTimeSupport();
    registerFallbackValue(DateRange(DateTime.utc(2026), DateTime.utc(2026)));
  });

  /// Skala teks 2x pada lebar 360dp: pengaturan aksesibilitas yang umum untuk
  /// pengguna lansia, yaitu kelompok utama pengguna aplikasi pengingat obat.
  Future<void> useLargeText(WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  Future<void> narrow(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    await tester.pumpAndSettle();
  }

  const longName = 'Paracetamol 500 mg tablet salut selaput generik kemasan besar';

  testWidgets('Beranda dengan dosis, ringkasan, dan aksi', (tester) async {
    await useLargeText(tester);
    final dashboard = _MockDashboardRepository();
    when(() => dashboard.today()).thenAnswer(
          (_) async => [
        fakeDose(logId: 'a', name: longName, instructions: 'Diminum setelah makan dengan air putih'),
        fakeDose(logId: 'b', name: 'Amoxicillin', status: LogStatus.missed),
        fakeDose(logId: 'c', name: 'Vitamin C', status: LogStatus.taken),
      ],
    );
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());

    await pumpAuthenticatedApp(tester, dashboardRepository: dashboard);
    await narrow(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Daftar obat dengan nama panjang', (tester) async {
    await useLargeText(tester);
    final meds = _MockMedicationRepository();
    when(() => meds.list(page: any(named: 'page'), size: any(named: 'size'), active: any(named: 'active')))
        .thenAnswer(
          (_) async => PageResponse(
        items: [
          fakeMedication(id: 'm1', name: longName, isActive: false),
          fakeMedication(id: 'm2', name: 'Amoxicillin'),
        ],
        page: 0,
        size: 20,
        totalItems: 2,
        totalPages: 1,
      ),
    );
    await pumpAuthenticatedApp(
      tester,
      overrides: [medicationRepositoryProvider.overrideWithValue(meds)],
    );
    await tester.tap(find.byKey(const Key('home_medications')));
    await tester.pumpAndSettle();
    await narrow(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Riwayat dosis dengan filter dan item panjang', (tester) async {
    await useLargeText(tester);
    final tracking = _MockTrackingRepository();
    when(
          () => tracking.list(
        page: any(named: 'page'),
        size: any(named: 'size'),
        range: any(named: 'range'),
        status: any(named: 'status'),
        medicationId: any(named: 'medicationId'),
      ),
    ).thenAnswer(
          (_) async => PageResponse(
        items: [
          fakeHistoryLog(id: 'l1', name: longName),
          fakeHistoryLog(id: 'l2', status: LogStatus.missed),
        ],
        page: 0,
        size: 20,
        totalItems: 2,
        totalPages: 1,
      ),
    );
    await pumpAuthenticatedApp(
      tester,
      overrides: [trackingRepositoryProvider.overrideWithValue(tracking)],
    );
    await tester.tap(find.byKey(const Key('home_history')));
    await tester.pumpAndSettle();
    await narrow(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Kepatuhan: grafik tren dengan label ikut membesar', (tester) async {
    await useLargeText(tester);
    final tracking = _MockTrackingRepository();
    when(() => tracking.adherence(range: any(named: 'range'), medicationId: any(named: 'medicationId')))
        .thenAnswer((_) async => fakeReport());
    await pumpAuthenticatedApp(
      tester,
      overrides: [trackingRepositoryProvider.overrideWithValue(tracking)],
    );
    await tester.tap(find.byKey(const Key('home_adherence')));
    await tester.pumpAndSettle();
    await narrow(tester);

    await tester.dragUntilVisible(
      find.byKey(const Key('trend_chart')),
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('trend_chart')), findsOneWidget);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('trend_chart')), findsOneWidget);
  });
}